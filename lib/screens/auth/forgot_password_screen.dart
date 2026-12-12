import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants.dart';
import '../../services/api_service.dart';
import '../../l10n/generated/app_localizations.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final apiService = Provider.of<ApiService>(context, listen: false);
    final l10n = AppLocalizations.of(context);
    try {
      final response = await apiService.forgotPassword(_emailController.text.trim());
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        setState(() {
          _successMessage = body['detail']?.toString() ?? l10n.forgotPasswordDefaultSuccess;
        });
      } else {
        setState(() {
          _errorMessage = body['detail']?.toString() ?? l10n.forgotPasswordDefaultFailure;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = l10n.forgotPasswordNetworkError;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppConstants.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppConstants.primaryContainer,
                    borderRadius: BorderRadius.circular(22.0),
                  ),
                  child: const Icon(Icons.lock_reset_rounded, color: AppConstants.onPrimaryContainer, size: 36.0),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Center(
                child: Text(
                  l10n.forgotPasswordTitle,
                  style: GoogleFonts.inter(
                    textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppConstants.onSurface),
                  ),
                ),
              ),
              const SizedBox(height: 6.0),
              Center(
                child: Text(
                  l10n.forgotPasswordSubtitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppConstants.onSurfaceVariant),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.errorContainer,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppConstants.onErrorContainer, size: 20.0),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(fontSize: 12, color: AppConstants.onErrorContainer, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_successMessage != null)
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryContainer,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, color: AppConstants.onPrimaryContainer, size: 20.0),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Text(
                          _successMessage!,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(fontSize: 12, color: AppConstants.onPrimaryContainer, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l10n.forgotPasswordEmailLabel,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.forgotPasswordEmailRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _handleSubmit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              l10n.forgotPasswordSendLink,
                              style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 16, color: AppConstants.primary),
                        label: Text(
                          l10n.forgotPasswordBackToSignIn,
                          style: GoogleFonts.inter(textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppConstants.primary)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
