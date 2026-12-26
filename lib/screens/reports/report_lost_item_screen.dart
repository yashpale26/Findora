import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../queries/models/item_report_model.dart';
import '../../services/lost_report_service.dart';
import '../../theme/app_colors.dart';

class ReportLostItemScreen extends StatefulWidget {
  const ReportLostItemScreen({super.key, required String initialItemName});

  @override
  State<ReportLostItemScreen> createState() => _ReportLostItemScreenState();
}

class _ReportLostItemScreenState extends State<ReportLostItemScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _characteristicInputController =
  TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _lostImage;
  List<String> _characteristics = <String>[];

  bool _isFinding = false;
  bool _hasSearched = false;
  String? _statusMessage;
  List<ItemMatchComparison> _matches = <ItemMatchComparison>[];

  @override
  void dispose() {
    _itemNameController.dispose();
    _characteristicInputController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.surfaceLight,
      prefixIcon: Icon(icon, color: AppColors.coralDark),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.coralDark, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.coralDarkest, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.coralDarkest, width: 1.8),
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: AppColors.ivory),
        ),
        backgroundColor:
        isError ? AppColors.coralDarkest : AppColors.cyanDarkest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickGalleryImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (!mounted || picked == null) return;
      setState(() {
        // Strictly single image per report
        _lostImage = File(picked.path);
      });
    } catch (_) {
      _showSnack(
        'Unable to open gallery. Please check storage/media permissions.',
        isError: true,
      );
    }
  }

  void _addCharacteristic() {
    final String val = _characteristicInputController.text.trim();
    if (val.isEmpty) return;
    setState(() {
      _characteristics = <String>[..._characteristics, val];
      _characteristicInputController.clear();
    });
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    final String day = picked.day.toString().padLeft(2, '0');
    final String month = picked.month.toString().padLeft(2, '0');
    _dateController.text = '$day/$month/${picked.year}';
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    _timeController.text = picked.format(context);
  }

  Future<void> _handleFindMatches() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isFinding = true;
      _hasSearched = false;
      _matches = <ItemMatchComparison>[];
      _statusMessage = null;
    });

    final LostMatchSearchResult result =
    await LostReportService.submitLostAndFindMatches(
      itemName: _itemNameController.text,
      imageFile: _lostImage,
      characteristics: _characteristics,
      location: _locationController.text,
      date: _dateController.text,
      time: _timeController.text,
      description: _descriptionController.text,
    );

    if (!mounted) return;

    setState(() {
      _isFinding = false;
      _hasSearched = true;
      _matches = result.matches;
      _statusMessage = result.message;
    });

    if (!result.success) {
      _showSnack(result.message, isError: true);
    } else if (_matches.isEmpty) {
      _showSnack(result.message, isError: true);
    } else {
      _showSnack(result.message);
    }
  }

  Future<void> _shareReportInPdf() async {
    if (_matches.isEmpty) {
      _showSnack(
        'PDF sharing is unavailable because no matching report was found.',
        isError: true,
      );
      return;
    }

    try {
      final ItemMatchComparison topMatch = _matches.first;
      final ItemReportModel found = topMatch.foundReport;
      final String generatedAt = DateTime.now().toString().split('.').first;
      final String lostCharsText = _characteristics.isEmpty
          ? 'None provided'
          : _characteristics.join('; ');
      final String foundCharsText = found.characteristics.isEmpty
          ? 'None recorded'
          : found.characteristics.join('; ');

      final pw.Document pdfDoc = pw.Document();
      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.copyWith(
            marginLeft: 24,
            marginRight: 24,
            marginTop: 28,
            marginBottom: 28,
          ),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'FINDORA - Item Match & Verification Report',
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Report ID: ${topMatch.reportId} | Generated On: $generatedAt',
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Overall Confidence Score: ${topMatch.overallConfidence.toStringAsFixed(1)}%',
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 14),
                pw.TableHelper.fromTextArray(
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  columnWidths: const <int, pw.TableColumnWidth>{
                    0: pw.FixedColumnWidth(76),
                    1: pw.FlexColumnWidth(1.45),
                    2: pw.FlexColumnWidth(1.30),
                    3: pw.FixedColumnWidth(54),
                  },
                  headers: const <String>[
                    'Field',
                    'Found Report',
                    'Lost Report',
                    'Score',
                  ],
                  headerStyle: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  data: <List<String>>[
                    <String>[
                      'Item Name',
                      found.itemName,
                      _itemNameController.text.trim(),
                      '${topMatch.nameSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Characteristics',
                      foundCharsText,
                      lostCharsText,
                      '${topMatch.characteristicsSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Location / Date / Time',
                      '${found.location} | ${found.date} | ${found.time}',
                      '${_locationController.text.trim()} | ${_dateController.text.trim()} | ${_timeController.text.trim()}',
                      '${topMatch.spatioTemporalSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Description',
                      found.description,
                      _descriptionController.text.trim(),
                      '${topMatch.descriptionSimilarity.toStringAsFixed(1)}%',
                    ],
                    if (topMatch.imageSimilarity != null)
                      <String>[
                        'Image Similarity',
                        'Uploaded Image',
                        'Uploaded Image',
                        '${topMatch.imageSimilarity!.toStringAsFixed(1)}%',
                      ],
                  ],
                ),
              ],
            );
          },
        ),
      );

      final bytes = await pdfDoc.save();
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${topMatch.reportId}_Findora_Match_Report.pdf',
      );
    } catch (_) {
      _showSnack(
        'Failed to generate or share PDF report.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasMatches = _matches.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Report Lost Item',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.lightBackgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // 1. Name of the Lost Item
                      TextFormField(
                        controller: _itemNameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter the name of the lost item.';
                          }
                          return null;
                        },
                        decoration: _fieldDecoration(
                          label: 'Name of the Lost Item',
                          hint: 'e.g., Bluetooth Earbuds',
                          icon: Icons.search_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Image Picker (Gallery only, optional, single image, no Analyse button)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.borderLight,
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Image Picker (Optional — 1 Image Max)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _isFinding ? null : _pickGalleryImage,
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(
                                _lostImage == null
                                    ? 'Select Image from Gallery'
                                    : 'Replace Gallery Image',
                              ),
                            ),
                            if (_lostImage != null) ...<Widget>[
                              const SizedBox(height: 12),
                              Stack(
                                alignment: Alignment.topRight,
                                children: <Widget>[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      _lostImage!,
                                      width: double.infinity,
                                      height: 180,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: CircleAvatar(
                                      backgroundColor:
                                      AppColors.black.withValues(alpha: 0.65),
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.close,
                                          color: AppColors.ivory,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            setState(() => _lostImage = null),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Characteristics Field (Manual input)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.borderLight,
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Characteristics',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Add category, brand, color, condition, or identifying marks.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: TextField(
                                    controller: _characteristicInputController,
                                    decoration: _fieldDecoration(
                                      label: 'Characteristic',
                                      hint: 'e.g., Brand: Boult, Color: Black',
                                      icon: Icons.label_outline,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  onPressed: _addCharacteristic,
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                            if (_characteristics.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _characteristics.length,
                                separatorBuilder: (_, _) =>
                                const SizedBox(height: 6),
                                itemBuilder: (BuildContext context, int i) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.coralLight
                                          .withValues(alpha: 0.6),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            _characteristics[i],
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.black,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: AppColors.coralDark,
                                          ),
                                          onPressed: () => setState(
                                                () => _characteristics.removeAt(i),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 4. Location, Date and Time Fields
                      TextFormField(
                        controller: _locationController,
                        textInputAction: TextInputAction.next,
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter the lost location.';
                          }
                          return null;
                        },
                        decoration: _fieldDecoration(
                          label: 'Location',
                          hint: 'Where did you lose the item?',
                          icon: Icons.location_on_outlined,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _dateController,
                              validator: (String? v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter date';
                                }
                                return null;
                              },
                              decoration: _fieldDecoration(
                                label: 'Date',
                                hint: 'DD/MM/YYYY',
                                icon: Icons.calendar_today_outlined,
                                suffixIcon: IconButton(
                                  icon:
                                  const Icon(Icons.edit_calendar_outlined),
                                  onPressed: _pickDate,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _timeController,
                              validator: (String? v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter time';
                                }
                                return null;
                              },
                              decoration: _fieldDecoration(
                                label: 'Time',
                                hint: 'e.g., 11:30 AM',
                                icon: Icons.access_time_outlined,
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.schedule_outlined),
                                  onPressed: _pickTime,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 5. Description Field
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        textInputAction: TextInputAction.done,
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Please enter a description of the lost item.';
                          }
                          return null;
                        },
                        decoration: _fieldDecoration(
                          label: 'Description',
                          hint: 'Describe the item and where you lost it...',
                          icon: Icons.description_outlined,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 6. Find Button
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _isFinding ? null : _handleFindMatches,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.coral,
                            foregroundColor: AppColors.ivory,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isFinding
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.ivory,
                            ),
                          )
                              : const Icon(Icons.manage_search_rounded),
                          label: Text(
                            _isFinding ? 'Searching Matches...' : 'Find',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 7. Analysis Report / No-Match Feedback
                if (_hasSearched && _statusMessage != null) ...<Widget>[
                  const SizedBox(height: 24),
                  if (!hasMatches)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.coralLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.coralDark),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.coralDarkest,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: const TextStyle(
                                color: AppColors.coralDarkest,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._matches.map(
                          (ItemMatchComparison m) => Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.cyanDark,
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'FINDORA — Item Match & Verification Report',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Report ID: ${m.reportId} | Confidence: ${m.overallConfidence.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.cyanDark,
                              ),
                            ),
                            const Divider(height: 20),
                            Text(
                              'Found Item: ${m.foundReport.itemName} (${m.nameSimilarity.toStringAsFixed(1)}% match)',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            Text(
                              'Characteristics Similarity: ${m.characteristicsSimilarity.toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            Text(
                              'Location / Date / Time Similarity: ${m.spatioTemporalSimilarity.toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            Text(
                              'Description Similarity: ${m.descriptionSimilarity.toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            if (m.imageSimilarity != null)
                              Text(
                                'Image Similarity: ${m.imageSimilarity!.toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 13.5),
                              ),
                          ],
                        ),
                      ),
                    ),

                  // 8. Share Report in PDF (Enabled ONLY when matches exist)
                  if (hasMatches) ...<Widget>[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _shareReportInPdf,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.cyanDark,
                          foregroundColor: AppColors.ivory,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: const Text(
                          'Share Report in PDF',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}