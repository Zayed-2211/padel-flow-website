import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../providers/pro_provider.dart';
import '../widgets/gradient_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  // Usage Stats
  int _createdThisMonth = 0;
  int _maxTournaments = 3;
  bool _loadingStats = true;
  String? _proExpiryDate;
  DateTime? _birthdate;

  @override
  void initState() {
    super.initState();
    _loadProfileAndStats();
  }

  Future<void> _loadProfileAndStats() async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final doc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.email)
                .get();
        if (doc.exists && mounted) {
          final data = doc.data();
          if (data != null && data['birthdate'] != null) {
            setState(() {
              _birthdate = (data['birthdate'] as Timestamp).toDate();
            });
          }
        }
      }

      final proProvider = Provider.of<ProProvider>(context, listen: false);
      _maxTournaments = proProvider.getMaxTournaments();

      // 1. Calculate Monthly Usage
      final userTournaments = await _authService.getUserTournaments();
      final now = DateTime.now();
      int count = 0;

      for (final t in userTournaments) {
        if (t['role'] == 'Admin') {
          DateTime? joinedAt;
          if (t['joinedAt'] is Timestamp) {
            joinedAt = (t['joinedAt'] as Timestamp).toDate();
          } else if (t['joinedAt'] is String) {
            joinedAt = DateTime.tryParse(t['joinedAt']);
          }

          if (joinedAt != null &&
              joinedAt.year == now.year &&
              joinedAt.month == now.month) {
            count++;
          }
        }
      }

      // 2. Get Pro Expiry if Pro
      String? expiryString;
      if (proProvider.isPro && !proProvider.isAdmin) {
        try {
          final customerInfo = await Purchases.getCustomerInfo();
          final entitlement = customerInfo.entitlements.all['pro'];
          if (entitlement != null &&
              entitlement.isActive &&
              entitlement.expirationDate != null) {
            final exp = DateTime.parse(entitlement.expirationDate!);
            final daysLeft = exp.difference(now).inDays;
            expiryString =
                daysLeft > 365 ? 'Lifetime Access' : '$daysLeft days left';
          } else if (entitlement != null &&
              entitlement.isActive &&
              entitlement.expirationDate == null) {
            expiryString = 'Lifetime Access';
          }
        } catch (e) {
          print('Error fetching RC info: $e');
        }
      }

      if (mounted) {
        setState(() {
          _createdThisMonth = count;
          _proExpiryDate = expiryString;
          _loadingStats = false;
        });
      }
    } catch (e) {
      print('Error loading stats: $e');
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<void> _showEditProfileDialog() async {
    final nameController = TextEditingController(
      text: _authService.currentUserName,
    );
    DateTime? tempBirthdate = _birthdate;

    await showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setDialogState) {
              return GradientDialog(
                title: 'Edit Profile',
                subtitle: 'Update your personal information',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        labelStyle: TextStyle(
                          color: AppTheme.getTextSecondary(context),
                        ),
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppTheme.primaryTeal,
                        ),
                        filled: true,
                        fillColor: AppTheme.getSurface(context),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: tempBirthdate ?? DateTime(2000),
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data:
                                  AppTheme.isDark(context)
                                      ? ThemeData.dark()
                                      : ThemeData.light(),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setDialogState(() => tempBirthdate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.getSurface(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cake_outlined,
                              color: AppTheme.primaryTeal,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              tempBirthdate != null
                                  ? DateFormat(
                                    'MMM d, yyyy',
                                  ).format(tempBirthdate!)
                                  : 'Select Birthdate',
                              style: TextStyle(
                                color:
                                    tempBirthdate != null
                                        ? AppTheme.getTextPrimary(context)
                                        : AppTheme.getTextSecondary(context),
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.calendar_month,
                              color: AppTheme.getTextSecondary(context),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          final newName = nameController.text.trim();
                          if (newName.isEmpty) return;

                          try {
                            // Update Auth
                            await _authService.updateDisplayName(newName);

                            // Update Firestore
                            final user = _authService.currentUser;
                            if (user != null && tempBirthdate != null) {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user.email)
                                  .set({
                                    'birthdate': Timestamp.fromDate(
                                      tempBirthdate!,
                                    ),
                                  }, SetOptions(merge: true));
                            }

                            if (mounted) {
                              Navigator.pop(context);
                              setState(() {
                                _birthdate = tempBirthdate;
                              });
                              AppTheme.showSuccess(context, 'Profile updated');
                            }
                          } catch (e) {
                            AppTheme.showError(
                              context,
                              'Error updating profile: $e',
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryTeal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Save Changes',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  Future<void> _handleSignOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) AppTheme.showError(context, 'Error signing out: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final email = _authService.currentUserEmail ?? 'No Email';
    final displayName = user?.displayName ?? 'User';

    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.getTextPrimary(context),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Removed direct Edit button, moved to body interaction or kept minimal
        ],
      ),
      body: Stack(
        children: [
          Container(
            height: 250,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.getCard(context),
                  AppTheme.getBackground(context),
                ],
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),

                  // Name & Email (Clickable to Edit)
                  InkWell(
                    onTap: _showEditProfileDialog,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.getTextPrimary(context),
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  email,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: AppTheme.getTextSecondary(context),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.getSurface(context),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.edit,
                              color: AppTheme.getTextPrimary(context),
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Subscription Card
                  Consumer<ProProvider>(
                    builder: (context, pro, _) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.getCard(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                pro.isPro || pro.isAdmin
                                    ? AppTheme.primaryTeal.withOpacity(0.3)
                                    : AppTheme.getBorder(context),
                            width: pro.isPro || pro.isAdmin ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  pro.isAdmin
                                      ? FontAwesomeIcons.crown
                                      : (pro.isPro
                                          ? Icons.verified
                                          : Icons.person_outline),
                                  color:
                                      pro.isAdmin
                                          ? const Color(0xFFFFD700)
                                          : AppTheme.primaryTeal,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  pro.isAdmin
                                      ? 'Administrator'
                                      : (pro.isPro
                                          ? 'Pro Member'
                                          : 'Free Plan'),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.getTextPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Divider(height: 1),
                            const SizedBox(height: 20),

                            // Usage Stats
                            if (pro.isAdmin)
                              _buildInfoRow(
                                context,
                                'Tournaments',
                                'Unlimited',
                                Icons.all_inclusive,
                              )
                            else ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Monthly Tournaments',
                                    style: TextStyle(
                                      color: AppTheme.getTextSecondary(context),
                                    ),
                                  ),
                                  Text(
                                    '$_createdThisMonth / $_maxTournaments',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          _createdThisMonth >= _maxTournaments
                                              ? AppTheme.errorRed
                                              : AppTheme.successGreen,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value:
                                    _createdThisMonth /
                                    (_maxTournaments == 0
                                        ? 1
                                        : _maxTournaments),
                                backgroundColor: AppTheme.getSurface(context),
                                color:
                                    _createdThisMonth >= _maxTournaments
                                        ? AppTheme.errorRed
                                        : AppTheme.primaryTeal,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              const SizedBox(height: 20),
                              _buildInfoRow(
                                context,
                                'Remaining',
                                '${_maxTournaments - _createdThisMonth} tournaments',
                                Icons.event_available_outlined,
                              ),
                            ],

                            if (pro.isPro &&
                                !pro.isAdmin &&
                                _proExpiryDate != null) ...[
                              const SizedBox(height: 16),
                              _buildInfoRow(
                                context,
                                'Plan Expiry',
                                _proExpiryDate!,
                                Icons.timer_outlined,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 40),

                  // Sign Out Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: _handleSignOut,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppTheme.errorRed,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        foregroundColor: AppTheme.errorRed,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout_rounded),
                          SizedBox(width: 12),
                          Text(
                            'Sign Out',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          if (_loadingStats)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryTeal),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: AppTheme.getTextSecondary(context).withOpacity(0.7),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.getTextSecondary(context),
            fontSize: 14,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: AppTheme.getTextPrimary(context),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
