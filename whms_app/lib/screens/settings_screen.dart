import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../theme/app_theme.dart';

/// API provider options.
enum ApiProvider { anthropic, azure }

/// Read the API key from .env.
Future<String?> getApiKey() async => dotenv.env['ANTHROPIC_API_KEY'];

/// Read the provider choice.
Future<ApiProvider> getApiProvider() async => ApiProvider.anthropic;

/// Read the Azure endpoint.
Future<String?> getAzureEndpoint() async => null;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.green50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppColors.green500,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AI verification is active via Azure Foundry. '
                            'Real image comparison and tool calling enabled.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.gray900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _InfoRow(
                    label: 'Provider',
                    value: 'Anthropic (api.anthropic.com)',
                  ),
                  const _InfoRow(label: 'Model', value: 'claude-sonnet-4-5'),
                  const _InfoRow(
                    label: 'Tool calling',
                    value: 'get_location_standards + log_compliance_record',
                  ),
                  const _InfoRow(
                    label: 'Voice languages',
                    value: 'hi-IN + en-IN',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.gray600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: AppColors.gray900),
            ),
          ),
        ],
      ),
    );
  }
}
