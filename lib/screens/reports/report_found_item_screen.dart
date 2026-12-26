import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../services/found_report_service.dart';
import '../../theme/app_colors.dart';

class ReportFoundItemScreen extends StatefulWidget {
  const ReportFoundItemScreen({super.key});

  @override
  State<ReportFoundItemScreen> createState() => _ReportFoundItemScreenState();
}

class _ReportFoundItemScreenState extends State<ReportFoundItemScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _customCharacteristicController =
  TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  List<String> _characteristics = <String>[];

  bool _isAnalysing = false;
  bool _isSubmitting = false;

  // Optional custom Python FastAPI endpoint passed via --dart-define=ML_API_URL=...
  static const String _mlApiUrl = String.fromEnvironment(
    'ML_API_URL',
    defaultValue: '',
  );

  @override
  void dispose() {
    _itemNameController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _descriptionController.dispose();
    _customCharacteristicController.dispose();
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
      prefixIcon: Icon(icon, color: AppColors.cyanDark),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.cyanDark, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.coralDarkest, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.coralDarkest,
          width: 1.8,
        ),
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

  Future<void> _pickSingleImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (!mounted || picked == null) return;

      setState(() {
        // Strictly single image per report: replaces any previously chosen image
        _selectedImage = File(picked.path);
        _characteristics = <String>[];
      });
    } catch (_) {
      _showSnack(
        'Unable to access ${source == ImageSource.camera ? 'camera' : 'gallery'}. Check app permissions.',
        isError: true,
      );
    }
  }

  void _clearSelectedImage() {
    setState(() {
      _selectedImage = null;
      _characteristics = <String>[];
    });
  }

  Future<void> _handleAnalyseImage() async {
    FocusScope.of(context).unfocus();

    if (_selectedImage == null) {
      _showSnack(
        'Please capture or select one item image before clicking Analyse.',
        isError: true,
      );
      return;
    }

    if (_mlApiUrl.trim().isEmpty) {
      _showSnack(
        'Custom Python ML endpoint not configured yet. Start your FastAPI model server and pass --dart-define=ML_API_URL=http://<host>:<port>/analyse-found-item.',
        isError: true,
      );
      return;
    }

    setState(() => _isAnalysing = true);

    try {
      final Uri uri = Uri.parse(_mlApiUrl.trim());
      final http.MultipartRequest request = http.MultipartRequest('POST', uri);
      request.fields['item_name'] = _itemNameController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();
      request.files.add(
        await http.MultipartFile.fromPath('image', _selectedImage!.path),
      );

      final http.StreamedResponse streamedResponse = await request.send();
      final http.Response response =
      await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        setState(() => _isAnalysing = false);
        _showSnack(
          'ML analysis failed (HTTP ${response.statusCode}).',
          isError: true,
        );
        return;
      }

      final dynamic decoded = jsonDecode(response.body);
      final List<String> extracted = <String>[];

      if (decoded is Map<String, dynamic>) {
        if (decoded['characteristics'] is List) {
          for (final dynamic item in decoded['characteristics'] as List) {
            final String text = item.toString().trim();
            if (text.isNotEmpty) extracted.add(text);
          }
        } else {
          for (final String key in <String>[
            'category',
            'brand',
            'color',
            'identifying_characteristics',
            'condition',
          ]) {
            final dynamic val = decoded[key];
            if (val != null && val.toString().trim().isNotEmpty) {
              extracted.add('$key: ${val.toString().trim()}');
            }
          }
        }
      }

      setState(() {
        _isAnalysing = false;
        _characteristics = extracted;
      });

      if (extracted.isEmpty) {
        _showSnack(
          'ML service responded without characteristics. You can add them manually below.',
          isError: true,
        );
      } else {
        _showSnack('Characteristics extracted from image.');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isAnalysing = false);
      _showSnack(
        'Could not reach the Python ML service. Verify server URL and network connection.',
        isError: true,
      );
    }
  }

  void _addCharacteristicManually() {
    final String value = _customCharacteristicController.text.trim();
    if (value.isEmpty) return;
    setState(() {
      _characteristics = <String>[..._characteristics, value];
      _customCharacteristicController.clear();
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

  Future<void> _handleSubmitReport() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_selectedImage == null) {
      _showSnack(
        'Please capture or choose one photograph of the found item.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final FoundReportResult result = await FoundReportService.submitFoundReport(
      itemName: _itemNameController.text,
      imageFile: _selectedImage!,
      characteristics: _characteristics,
      location: _locationController.text,
      date: _dateController.text,
      time: _timeController.text,
      description: _descriptionController.text,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!result.success) {
      _showSnack(result.message, isError: true);
      return;
    }

    _showSnack(result.message);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Report Found Item',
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. Name of the Found Item
                  TextFormField(
                    controller: _itemNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter the name of the found item.';
                      }
                      return null;
                    },
                    decoration: _fieldDecoration(
                      label: 'Name of the Found Item',
                      hint: 'e.g., Bluetooth Earbuds',
                      icon: Icons.inventory_2_outlined,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Image Picker (Single image only: Camera or Gallery)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight, width: 1.3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Image Picker (1 Image Only)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isSubmitting || _isAnalysing
                                    ? null
                                    : () => _pickSingleImage(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_outlined),
                                label: const Text('Camera'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isSubmitting || _isAnalysing
                                    ? null
                                    : () => _pickSingleImage(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Gallery'),
                              ),
                            ),
                          ],
                        ),
                        if (_selectedImage != null) ...<Widget>[
                          const SizedBox(height: 14),
                          Stack(
                            alignment: Alignment.topRight,
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _selectedImage!,
                                  width: double.infinity,
                                  height: 200,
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
                                    onPressed: _clearSelectedImage,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),

                        // 3. Analyse Button
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: _isAnalysing || _isSubmitting
                                ? null
                                : _handleAnalyseImage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.cyanDark,
                              foregroundColor: AppColors.ivory,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: _isAnalysing
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.ivory,
                              ),
                            )
                                : const Icon(Icons.auto_awesome),
                            label: Text(
                              _isAnalysing ? 'Analysing...' : 'Analyse',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Characteristics Field (List populated by Analyse + optional manual item)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight, width: 1.3),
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
                          'Category, Brand, Color, Identifying Characteristics, and Condition appear here after scanning.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_characteristics.isEmpty)
                          const Text(
                            'No characteristics scanned yet.',
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textMuted,
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _characteristics.length,
                            separatorBuilder: (_, _) =>
                            const SizedBox(height: 6),
                            itemBuilder: (BuildContext context, int index) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cyanLight
                                      .withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        _characteristics[index],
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
                                      onPressed: () {
                                        setState(() {
                                          _characteristics.removeAt(index);
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _customCharacteristicController,
                                decoration: _fieldDecoration(
                                  label: 'Add Characteristic',
                                  hint: 'e.g., Color: Black',
                                  icon: Icons.label_outline,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: _addCharacteristicManually,
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Location, Date and Time Section
                  TextFormField(
                    controller: _locationController,
                    textInputAction: TextInputAction.next,
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter the found location.';
                      }
                      return null;
                    },
                    decoration: _fieldDecoration(
                      label: 'Location',
                      hint: 'Where was the item found?',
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
                              icon: const Icon(Icons.edit_calendar_outlined),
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

                  // 6. Description Field
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    textInputAction: TextInputAction.done,
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter a description of the found item.';
                      }
                      return null;
                    },
                    decoration: _fieldDecoration(
                      label: 'Description',
                      hint: 'Describe where and how you found the item...',
                      icon: Icons.description_outlined,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 7. Report Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _handleSubmitReport,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.ivory,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.ivory,
                        ),
                      )
                          : const Text(
                        'Report',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}