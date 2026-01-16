import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/sponsor_model.dart';
import '../services/sponsor_service.dart';
import 'package:intl/intl.dart';

/// Admin-only screen for managing sponsors
class SponsorManagementScreen extends StatefulWidget {
  const SponsorManagementScreen({super.key});

  @override
  State<SponsorManagementScreen> createState() => _SponsorManagementScreenState();
}

class _SponsorManagementScreenState extends State<SponsorManagementScreen> {
  final SponsorService _sponsorService = SponsorService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: Text(
          'Manage Sponsors',
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        backgroundColor: AppTheme.getBackground(context),
        iconTheme: IconThemeData(color: AppTheme.getTextPrimary(context)),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showSponsorDialog(context),
        backgroundColor: AppTheme.primaryTeal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<Sponsor>>(
        stream: _sponsorService.getAllSponsors(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading sponsors',
                style: TextStyle(color: AppTheme.getTextSecondary(context)),
              ),
            );
          }

          final sponsors = snapshot.data ?? [];

          if (sponsors.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.campaign_outlined,
                    size: 64,
                    color: AppTheme.getTextSecondary(context),
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text(
                    'No sponsors yet',
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Text(
                    'Tap + to add your first sponsor',
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            itemCount: sponsors.length,
            itemBuilder: (context, index) {
              final sponsor = sponsors[index];
              return _buildSponsorCard(sponsor);
            },
          );
        },
      ),
    );
  }

  Widget _buildSponsorCard(Sponsor sponsor) {
    final isExpired = sponsor.endDate != null && sponsor.endDate!.isBefore(DateTime.now());
    final statusColor = sponsor.isActive && !isExpired
        ? AppTheme.successGreen
        : AppTheme.errorRed;
    final statusText = !sponsor.isActive
        ? 'Inactive'
        : isExpired
            ? 'Expired'
            : 'Active';

    return Card(
      color: AppTheme.getCard(context),
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: () => _showSponsorDialog(context, sponsor: sponsor),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sponsor.name,
                      style: TextStyle(
                        color: AppTheme.getTextPrimary(context),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Text(
                sponsor.summary.length > 100 
                    ? '${sponsor.summary.substring(0, 100)}...' 
                    : sponsor.summary,
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 13,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Wrap(
                spacing: AppTheme.spacingSmall,
                runSpacing: AppTheme.spacingSmall,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (sponsor.promoCode != null && sponsor.promoCode!.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_offer, size: 14, color: AppTheme.primaryTeal),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            sponsor.promoCode!,
                            style: TextStyle(
                              color: AppTheme.primaryTeal,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  if (sponsor.endDate != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event, size: 14, color: AppTheme.getTextSecondary(context)),
                        const SizedBox(width: 4),
                        Text(
                          'Ends ${DateFormat('MMM d, y').format(sponsor.endDate!)}',
                          style: TextStyle(
                            color: AppTheme.getTextSecondary(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(
                      sponsor.isActive ? Icons.visibility : Icons.visibility_off,
                      color: AppTheme.getTextSecondary(context),
                      size: 20,
                    ),
                    onPressed: () => _sponsorService.toggleSponsorActive(
                      sponsor.id,
                      !sponsor.isActive,
                    ),
                    tooltip: sponsor.isActive ? 'Deactivate' : 'Activate',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline,
                      color: AppTheme.errorRed,
                      size: 20,
                    ),
                    onPressed: () => _confirmDelete(sponsor),
                    tooltip: 'Delete',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Sponsor sponsor) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.getCard(context),
        title: Text(
          'Delete Sponsor',
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        content: Text(
          'Are you sure you want to delete "${sponsor.name}"?',
          style: TextStyle(color: AppTheme.getTextSecondary(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondary(context))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _sponsorService.deleteSponsor(sponsor.id);
    }
  }

  Future<void> _showSponsorDialog(BuildContext context, {Sponsor? sponsor}) async {
    final isEditing = sponsor != null;
    final nameController = TextEditingController(text: sponsor?.name ?? '');
    final summaryController = TextEditingController(text: sponsor?.summary ?? '');
    final linkController = TextEditingController(text: sponsor?.link ?? '');
    final descriptionController = TextEditingController(text: sponsor?.description ?? '');
    final promoCodeController = TextEditingController(text: sponsor?.promoCode ?? '');
    final phoneController = TextEditingController(text: sponsor?.phone ?? '');
    DateTime? selectedEndDate = sponsor?.endDate;
    bool isActive = sponsor?.isActive ?? true;

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.getCard(context),
          title: Text(
            isEditing ? 'Edit Sponsor' : 'Add Sponsor',
            style: TextStyle(color: AppTheme.getTextPrimary(context)),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    controller: nameController,
                    label: 'Sponsor Name *',
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildTextField(
                    controller: summaryController,
                    label: 'Summary *',
                    hint: 'Short text for carousel',
                    maxLines: 2,
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildTextField(
                    controller: linkController,
                    label: 'Website Link (Optional)',
                    hint: 'https://example.com',
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildTextField(
                    controller: descriptionController,
                    label: 'Description *',
                    hint: 'Full description for detail page',
                    maxLines: 3,
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildTextField(
                    controller: promoCodeController,
                    label: 'Promo Code (Optional)',
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildTextField(
                    controller: phoneController,
                    label: 'Phone Number (Optional)',
                    hint: '+1 234 567 8900',
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedEndDate ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                      );
                      if (date != null) {
                        setDialogState(() => selectedEndDate = date);
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'End Date (Optional)',
                        labelStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                        border: const OutlineInputBorder(),
                        suffixIcon: selectedEndDate != null
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () => setDialogState(() => selectedEndDate = null),
                              )
                            : null,
                      ),
                      child: Text(
                        selectedEndDate != null
                            ? DateFormat('MMM d, yyyy').format(selectedEndDate!)
                            : 'No end date',
                        style: TextStyle(
                          color: selectedEndDate != null
                              ? AppTheme.getTextPrimary(context)
                              : AppTheme.getTextSecondary(context),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  // Active checkbox
                  CheckboxListTile(
                    title: Text(
                      'Active',
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                    ),
                    subtitle: Text(
                      isActive ? 'Sponsor is visible to users' : 'Sponsor is hidden',
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                        fontSize: 12,
                      ),
                    ),
                    value: isActive,
                    onChanged: (value) {
                      setDialogState(() => isActive = value ?? true);
                    },
                    activeColor: AppTheme.primaryTeal,
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: AppTheme.getTextSecondary(context))),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() != true) return;

                final newSponsor = Sponsor(
                  id: sponsor?.id ?? '',
                  name: nameController.text.trim(),
                  summary: summaryController.text.trim(),
                  link: linkController.text.trim().isEmpty
                      ? null
                      : linkController.text.trim(),
                  description: descriptionController.text.trim(),
                  promoCode: promoCodeController.text.trim().isEmpty
                      ? null
                      : promoCodeController.text.trim(),
                  phone: phoneController.text.trim().isEmpty
                      ? null
                      : phoneController.text.trim(),
                  endDate: selectedEndDate,
                  createdAt: sponsor?.createdAt ?? DateTime.now(),
                  isActive: isActive,
                );

                if (isEditing) {
                  await _sponsorService.updateSponsor(newSponsor);
                } else {
                  await _sponsorService.createSponsor(newSponsor);
                }

                if (context.mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
              ),
              child: Text(
                isEditing ? 'Save' : 'Add',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(color: AppTheme.getTextPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
        hintStyle: TextStyle(color: AppTheme.getTextSecondary(context).withOpacity(0.5)),
        border: const OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppTheme.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppTheme.primaryTeal),
        ),
      ),
    );
  }
}
