import base64
import io
import json
import os
import uuid
from dotenv import load_dotenv
load_dotenv()
from typing import List, Optional

import numpy as np
import requests
import tensorflow as tf
from fastapi import FastAPI, File, Form, HTTPException, Request, UploadFile
from fastapi.staticfiles import StaticFiles
from PIL import Image
from sklearn.metrics.pairwise import cosine_similarity
from tensorflow.keras.applications.mobilenet_v2 import (
    MobileNetV2,
    decode_predictions,
    preprocess_input,
)

app = FastAPI(title="Findora ML Service")

UPLOAD_DIR = "uploaded_images"
os.makedirs(UPLOAD_DIR, exist_ok=True)
app.mount("/images", StaticFiles(directory=UPLOAD_DIR), name="images")

base_model = MobileNetV2(weights="imagenet", include_top=True)
embedding_model = MobileNetV2(
    weights="imagenet", include_top=False, pooling="avg"
)


def _get_openrouter_keys() -> List[str]:
    keys = [
        os.getenv("OPENROUTER_API_KEY_1", "").strip(),
        os.getenv("OPENROUTER_API_KEY_2", "").strip(),
    ]
    return [k for k in keys if k]


def _ask_openrouter(messages: List[dict], model: str = "openrouter/free") -> Optional[str]:
    """Tries Key 1 first, then Key 2 if needed. Returns text or None."""
    for api_key in _get_openrouter_keys():
        try:
            resp = requests.post(
                "https://openrouter.ai/api/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": model,
                    "messages": messages,
                    "temperature": 0.2,
                },
                timeout=30,
            )
            if resp.status_code == 200:
                data = resp.json()
                choices = data.get("choices") or []
                if choices:
                    content = (choices[0].get("message") or {}).get("content")
                    if content and content.strip():
                        return content.strip()
        except Exception:
            continue
    return None


def _load_image_from_bytes(raw_bytes: bytes) -> Image.Image:
    if not raw_bytes:
        raise ValueError("Empty image data.")
    img = Image.open(io.BytesIO(raw_bytes))
    img.load()
    return img.convert("RGB")


def _load_found_image(found_image_url: str) -> tuple[bytes, Image.Image]:
    clean_url = found_image_url.strip()
    if not clean_url:
        raise ValueError("found_image_url is empty.")

    # Read directly from local folder if URL points to /images/<filename>
    if "/images/" in clean_url:
        filename = os.path.basename(clean_url.split("?")[0])
        local_path = os.path.join(UPLOAD_DIR, filename)
        if os.path.isfile(local_path):
            with open(local_path, "rb") as f:
                raw = f.read()
            return raw, _load_image_from_bytes(raw)

    resp = requests.get(clean_url, timeout=20)
    resp.raise_for_status()
    return resp.content, _load_image_from_bytes(resp.content)


def _dominant_color_name(pil_img: Image.Image) -> str:
    small = pil_img.convert("RGB").resize((32, 32))
    arr = np.asarray(small).reshape(-1, 3).astype(np.float32)
    r, g, b = arr.mean(axis=0)
    if max(r, g, b) < 55:
        return "Black / Dark"
    if min(r, g, b) > 195:
        return "White / Light"
    if r > g + 35 and r > b + 35:
        return "Red / Coral"
    if b > r + 30 and b > g + 15:
        return "Blue / Cyan"
    if g > r + 25 and g > b + 25:
        return "Green"
    if r > 170 and g > 110 and b < 80:
        return "Amber / Yellow"
    return "Mixed / Neutral"


def _extract_embedding(pil_img: Image.Image) -> np.ndarray:
    resized = pil_img.convert("RGB").resize((224, 224))
    arr = np.expand_dims(np.asarray(resized, dtype=np.float32), axis=0)
    processed = preprocess_input(arr)
    emb = embedding_model.predict(processed, verbose=0)
    return emb.reshape(1, -1)


@app.post("/upload-image")
async def upload_image(request: Request, image: UploadFile = File(...)):
    try:
        raw_bytes = await image.read()
        _load_image_from_bytes(raw_bytes)

        ext = os.path.splitext(image.filename or "")[1].lower()
        if ext not in {".jpg", ".jpeg", ".png", ".webp"}:
            ext = ".jpg"

        filename = f"{uuid.uuid4().hex}{ext}"
        file_path = os.path.join(UPLOAD_DIR, filename)
        with open(file_path, "wb") as f:
            f.write(raw_bytes)

        base_url = str(request.base_url).rstrip("/")
        return {"imageUrl": f"{base_url}/images/{filename}"}
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Image upload failed: {exc}")


@app.post("/analyse-found-item")
async def analyse_found_item(
        image: UploadFile = File(...),
        item_name: str = Form(default=""),
        description: str = Form(default=""),
):
    raw_bytes = await image.read()
    try:
        pil_img = _load_image_from_bytes(raw_bytes)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Invalid image: {exc}")

    # 1. Try OpenRouter vision first for better item details
    img_b64 = base64.b64encode(raw_bytes).decode("utf-8")
    ai_reply = _ask_openrouter(
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "type": "text",
                        "text": (
                            "Look at this item and return ONLY a JSON object with keys: "
                            "category, brand, color, identifying_characteristics, condition. "
                            f"Hint name: {item_name or 'none'}. Hint notes: {description or 'none'}."
                        ),
                    },
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:image/jpeg;base64,{img_b64}"},
                    },
                ],
            }
        ]
    )

    if ai_reply:
        cleaned = ai_reply.strip()
        if cleaned.startswith("```"):
            cleaned = cleaned.strip("`").replace("json", "", 1).strip()
        try:
            parsed = json.loads(cleaned)
            if isinstance(parsed, dict):
                result: List[str] = []
                for key, label in [
                    ("category", "Category"),
                    ("brand", "Brand"),
                    ("color", "Color"),
                    ("identifying_characteristics", "Identifying Characteristics"),
                    ("condition", "Condition"),
                ]:
                    val = parsed.get(key)
                    if val and str(val).strip().lower() not in {"", "none", "n/a", "unknown"}:
                        result.append(f"{label}: {str(val).strip()}")
                if result:
                    return {"characteristics": result}
        except Exception:
            pass

    # 2. Fallback to MobileNetV2 + color if OpenRouter is unavailable
    resized = pil_img.resize((224, 224))
    arr = np.expand_dims(np.asarray(resized, dtype=np.float32), axis=0)
    preds = base_model.predict(preprocess_input(arr), verbose=0)
    top_label = decode_predictions(preds, top=1)[0][0][1].replace("_", " ").title()
    color = _dominant_color_name(pil_img)

    characteristics: List[str] = [
        f"Category: {item_name.strip() if item_name.strip() else top_label}",
        f"Color: {color}",
        f"Visual Cue: {top_label}",
    ]
    if description.strip():
        characteristics.append(f"Context: {description.strip()}")

    return {"characteristics": characteristics}


@app.post("/image-similarity")
async def image_similarity(
        lost_image: UploadFile = File(...),
        found_image_url: Optional[str] = Form(default=None),
):
    if not found_image_url or not found_image_url.strip():
        raise HTTPException(status_code=400, detail="found_image_url is required.")

    lost_bytes = await lost_image.read()
    try:
        lost_pil = _load_image_from_bytes(lost_bytes)
        found_bytes, found_pil = _load_found_image(found_image_url)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Image loading error: {exc}")

    # 1. Try OpenRouter vision similarity score (0 to 100)
    lost_b64 = base64.b64encode(lost_bytes).decode("utf-8")
    found_b64 = base64.b64encode(found_bytes).decode("utf-8")
    ai_reply = _ask_openrouter(
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "type": "text",
                        "text": (
                            "Compare image 1 (lost item) and image 2 (found item). "
                            'Reply ONLY with JSON: {"similarity": <number 0 to 100>}'
                        ),
                    },
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:image/jpeg;base64,{lost_b64}"},
                    },
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:image/jpeg;base64,{found_b64}"},
                    },
                ],
            }
        ]
    )

    if ai_reply:
        cleaned = ai_reply.strip()
        if cleaned.startswith("```"):
            cleaned = cleaned.strip("`").replace("json", "", 1).strip()
        try:
            parsed = json.loads(cleaned)
            if isinstance(parsed, dict) and parsed.get("similarity") is not None:
                score = float(parsed["similarity"])
                if score <= 1.0:
                    score *= 100.0
                return {"similarity": round(max(0.0, min(100.0, score)), 2)}
        except Exception:
            pass

    # 2. Fallback to MobileNetV2 embedding similarity
    try:
        emb_a = _extract_embedding(lost_pil)
        emb_b = _extract_embedding(found_pil)
        sim = float(cosine_similarity(emb_a, emb_b)[0][0])
        score_pct = max(0.0, min(100.0, sim * 100.0))
        return {"similarity": round(score_pct, 2)}
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Similarity failed: {exc}")