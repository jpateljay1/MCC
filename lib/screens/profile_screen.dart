import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/app_provider.dart';
import '../services/drive_service.dart';
import '../main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DriveService _driveService = DriveService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  
  bool _isSignedIn = false;
  bool _isLoading = false;
  String? _logoBase64;
  Uint8List? _logoBytes;

  @override
  void initState() {
    super.initState();
    _checkSignInStatus();
    _initBillerInfo();
  }

  void _initBillerInfo() {
    final provider = Provider.of<AppProvider>(context, listen: false);
    _nameController.text = provider.billerName;
    _addressController.text = provider.billerAddress;
    _logoBase64 = provider.billerLogoBase64;
    if (_logoBase64 != null && _logoBase64!.isNotEmpty) {
      try {
        _logoBytes = base64Decode(_logoBase64!);
      } catch (e) {
        _logoBytes = null;
      }
    }
  }

  Future<void> _checkSignInStatus() async {
    // Check if user is signed in to Google Drive
    final account = await _driveService.signInSilently();
    if (mounted) {
      setState(() {
        _isSignedIn = account != null;
      });
    }
  }

  Future<void> _pickLogo() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 400, maxHeight: 400);
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        setState(() {
          _logoBase64 = base64String;
          _logoBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  void _clearLogo() {
    setState(() {
      _logoBase64 = null;
      _logoBytes = null;
    });
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    final provider = Provider.of<AppProvider>(context, listen: false);
    await provider.updateBillerInfo(
      _nameController.text.trim(),
      _addressController.text.trim(),
      _logoBase64,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully!')),
      );
    }
  }

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    try {
      final account = await _driveService.signIn();
      setState(() {
        _isSignedIn = account != null;
        _isLoading = false;
      });
      if (account == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sign-in failed. Please ensure google-services.json is configured.')),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign-in error: $e')),
        );
      }
    }
  }

  Future<void> _backup() async {
    setState(() => _isLoading = true);
    final success = await _driveService.backupDatabase();
    setState(() => _isLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(success ? 'Backup Successful!' : 'Backup Failed')),
      );
    }
  }

  Future<void> _restore() async {
    setState(() => _isLoading = true);
    final success = await _driveService.restoreDatabase();
    if (success && mounted) {
      final provider = Provider.of<AppProvider>(context, listen: false);
      await provider.loadParties();
      _initBillerInfo();
    }
    setState(() => _isLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(success ? 'Restore Successful! Data reloaded.' : 'Restore Failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: metalGradient,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Biller Details Section
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Biller Information',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                          ),
                          const SizedBox(height: 16),
                          
                          // Logo Picker UI
                          Row(
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey[350]!),
                                  boxShadow: [
                                    if (_logoBytes != null)
                                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                                  ],
                                ),
                                child: _logoBytes != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: Image.memory(_logoBytes!, fit: BoxFit.cover),
                                      )
                                    : Icon(Icons.add_photo_alternate, size: 36, color: Colors.grey[400]),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _pickLogo,
                                      icon: const Icon(Icons.image, size: 18),
                                      label: const Text('Add Biller Logo'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      ),
                                    ),
                                    if (_logoBytes != null) ...[
                                      const SizedBox(height: 6),
                                      TextButton.icon(
                                        onPressed: _clearLogo,
                                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                        label: const Text('Remove Logo', style: TextStyle(color: Colors.red)),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 0),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                    ]
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          // Name field
                          TextField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Biller Name',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.business),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Address field
                          TextField(
                            controller: _addressController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Biller Address',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.location_on),
                              alignLabelWithHint: true,
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          ElevatedButton(
                            onPressed: _saveProfile,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text('Save Profile', style: TextStyle(fontSize: 16)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Backup and Restore Section
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Backup and Restore',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                          ),
                          const SizedBox(height: 16),
                          if (kIsWeb) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 36,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    'Google Sync (Backup/Restore) is only supported on the Android application. On Web, your data is securely saved locally in your browser cache.',
                                    style: TextStyle(
                                      fontSize: 14, 
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            Row(
                              children: [
                                Icon(
                                  _isSignedIn ? Icons.cloud_done : Icons.cloud_off,
                                  size: 36,
                                  color: _isSignedIn ? Colors.green : Colors.grey,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    _isSignedIn 
                                        ? 'Connected to Google Drive' 
                                        : 'Google Drive Not Connected',
                                    style: TextStyle(
                                      fontSize: 15, 
                                      fontWeight: FontWeight.w600,
                                      color: _isSignedIn ? Colors.green[700] : Colors.grey[700],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Consumer<AppProvider>(
                              builder: (context, provider, child) {
                                return SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('Auto Backup on Actions'),
                                  subtitle: const Text('Backup automatically on create, edit, or delete'),
                                  value: provider.autoBackupEnabled,
                                  activeThumbColor: Theme.of(context).primaryColor,
                                  onChanged: (bool value) async {
                                    if (value) {
                                      if (!_isSignedIn) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Please connect Google Drive first.')),
                                        );
                                        await _signIn();
                                        if (!_isSignedIn) {
                                          return;
                                        }
                                      }
                                      await provider.updateAutoBackup(true);
                                    } else {
                                      await provider.updateAutoBackup(false);
                                    }
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            if (!_isSignedIn)
                              ElevatedButton.icon(
                                icon: const Icon(Icons.login),
                                label: const Text('Connect Google Drive'),
                                onPressed: _signIn,
                              )
                            else ...[
                              ElevatedButton.icon(
                                icon: const Icon(Icons.upload_file),
                                label: const Text('Backup to Drive'),
                                onPressed: _backup,
                                                        ),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.download),
                                label: const Text('Restore from Drive'),
                                onPressed: _restore,
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                              ),
                            ]
                          ]
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
