# Findora – AI-Based Lost and Found System

Findora is an AI-powered Lost and Found application developed using Flutter and Dart. It helps users report lost and found belongings and discover possible matches through image and text similarity techniques.

The application integrates Firebase for authentication and data storage, along with AI and machine learning techniques to improve the matching process.

## Features

- **User Authentication:** Register, log in, and securely manage user accounts.
- **Forgot Password:** Reset account passwords.
- **Lost Item Reporting:** Submit reports for belongings that have been lost.
- **Found Item Reporting:** Upload details and images of found belongings.
- **AI Integration:** Uses AI services to assist with item analysis.
- **Image-to-Image Similarity:** Compares images to identify visually similar items.
- **Text-to-Text Similarity:** Compares item descriptions to find relevant matches.
- **Explore Found Items:** Browse available found-item reports.
- **Match History:** View previously generated matching results.
- **User Profile:** View account information and manage the session.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application development |
| Dart | Application programming language |
| Android Studio | Development environment |
| Firebase Authentication | User registration and login |
| Cloud Firestore | Database management |
| Firebase Storage | Image storage |
| Python | Machine learning development |
| TensorFlow / Keras | Image classification and feature extraction |
| Scikit-learn | Text similarity and comparison |
| OpenRouter API | AI-powered processing |

## AI and Matching Approach

Findora uses image and text similarity techniques to identify potentially matching lost and found items.

1. Users submit item images and descriptions.
2. The image-processing component extracts relevant visual features.
3. The text-processing component analyses item descriptions.
4. Image and text similarity scores are calculated.
5. The system combines the available matching information to identify possible matches.
6. Matching results are displayed to the user and stored for future reference.

**Note:** Similarity scores indicate how closely two reports match; they do not guarantee that the items are identical.

## Application Screens

- Splash Screen
- Welcome Screen
- Registration Screen
- Login Screen
- Forgot Password Screen
- Main Dashboard
- Reports Screen
- Report Lost Item
- Report Found Item
- Explore Screen
- Item Details Screen
- Match Results
- Match History
- Profile Screen

## Project Structure

The project is organised into separate modules for screens, services, models, and other application components.

```text
Findora/
├── android/
├── assets/
├── lib/
│   ├── models/
│   ├── screens/
│   ├── services/
│   └── main.dart
├── test/
├── .gitignore
├── pubspec.yaml
└── README.md
```

*The structure above is illustrative. Adjust it to match the actual folders in your project.*

## Installation and Setup

1. Clone this repository:

```bash
git clone https://github.com/YOUR-USERNAME/Findora.git
```

2. Open the project folder in Android Studio.

3. Install Flutter dependencies:

```bash
flutter pub get
```

4. Configure Firebase for your own Firebase project.

5. Configure the required AI API credentials securely.

6. Configure the Python ML service if your implementation requires it.

7. Run the application:

```bash
flutter run
```

## Requirements

- Flutter SDK
- Dart SDK
- Android Studio
- Firebase project
- Required AI API configuration
- Python environment (if running the ML service separately)

## Project Objective

The main objective of Findora is to simplify the process of recovering lost belongings by connecting lost-item reports with relevant found-item reports using artificial intelligence and similarity-based matching techniques.

## Future Enhancements

- Push notifications for potential matches.
- Improved matching accuracy.
- Additional search and filtering options.
- In-app communication between users.
- More detailed match analytics.

## Author

**Findora – AI-Based Lost and Found System**

Developed as an academic project.

## License

This project is developed for academic and educational purposes.

## Screenshots:
<table>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/ae21cb43-9fd0-4f6f-8569-c5b9f30f7aaf" width="160" height="355" alt="Findora Screen 1"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/2beb4bed-6f6d-44cc-baae-93fcd8773246" width="160" height="355" alt="Findora Screen 2"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/933183db-2da4-4b07-a5dd-856216a1369d" width="160" height="355" alt="Findora Screen 3"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/1f7268d0-dd48-4d02-b4ab-5118d90fe1ce" width="160" height="355" alt="Findora Screen 4"/></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/c59ba1be-eb51-46ac-ad39-92319c1c73ca" width="160" height="355" alt="Findora Screen 5"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/8e4fd1aa-2edd-4b05-bf32-95f0473fd971" width="160" height="355" alt="Findora Screen 6"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/39b4d08b-bccc-4242-9ca8-96347e5246d2" width="160" height="355" alt="Findora Screen 7"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/3529e752-6ccc-4265-9312-d0530b7c0c79" width="160" height="355" alt="Findora Screen 8"/></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/58b95d8a-6105-4056-98c6-cc4d02cc6a1a" width="160" height="355" alt="Findora Screen 9"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/14f33068-e051-4561-a65a-6daddb166190" width="160" height="355" alt="Findora Screen 10"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/f46f5315-3fc0-4bd1-988e-d3e68343542f" width="160" height="355" alt="Findora Screen 11"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/8809239e-ccb0-4810-a834-96d44c0f8ad9" width="160" height="355" alt="Findora Screen 12"/></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/8c8d9dba-0a41-4e9a-ac0f-1bb4694c12b8" width="160" height="355" alt="Findora Screen 13"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/c81e0ac1-20d1-4600-a74e-1c564159c84b" width="160" height="355" alt="Findora Screen 14"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/943bf9bf-f8a0-4421-a60f-cc1ffe2144da" width="160" height="355" alt="Findora Screen 15"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/0342de8b-7cd6-4fd4-a833-62ce17ca82df" width="160" height="355" alt="Findora Screen 16"/></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/2af43696-2f52-4e42-b97f-798edb6c1f67" width="160" height="355" alt="Findora Screen 17"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/52d18318-c093-44e2-90ae-54e1ee4cc43c" width="160" height="355" alt="Findora Screen 18"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/2d8038ca-6ea9-46af-a145-d0ab3a0a9e47" width="160" height="355" alt="Findora Screen 19"/></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/c30c1a35-bf01-4020-8c6d-8733d533bba7" width="160" height="355" alt="Findora Screen 20"/></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/db70061c-4a5e-4424-b2f8-fcf0e6a0e48e" width="160" height="355" alt="Findora Screen 21"/></td>
    <td></td>
    <td></td>
    <td></td>
  </tr>
</table>
