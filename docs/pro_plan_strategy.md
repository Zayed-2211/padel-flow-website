# Pro Plan Pricing & Protection Strategy

## 🎯 Target Audience Analysis

### Who Uses This App?
1. **Padel Club Organizers** (Primary)
   - Run regular tournaments/mixers
   - Need reliable, professional tools
   - Budget: $10-50/month for club operations
   - Pain point: Manual scheduling, paper tracking

2. **Casual Players/Friends** (Secondary)
   - Organize weekend games
   - Budget: $0-10/month
   - Pain point: Keeping track of who played with whom

3. **Tournament Directors** (Premium)
   - Run large-scale events
   - Budget: $50-200/event
   - Pain point: Real-time updates, multiple courts

### Pricing Psychology
- **Padel players** are typically middle to upper-middle class
- Used to paying for court time ($20-40/hour)
- Value convenience and professionalism
- Willing to pay for tools that save time
- Prefer monthly subscriptions over one-time fees

---

## 💰 Recommended Pricing Tiers

### **FREE Plan** (Forever Free)
**Target:** Casual players, trial users

**Limits:**
- ✅ Unlimited local tournaments
- ✅ 3 online tournaments per month
- ✅ Up to 7 players per tournament
- ✅ Basic features (scheduling, scoring, stats)
- ✅ 7-day tournament expiry
- ❌ No priority support
- ❌ No tournament history export
- ❌ No custom branding

**Why these limits?**
- 3 tournaments/month = ~12/year (enough for casual use)
- 7 players = standard mixer size
- 7-day expiry encourages completion
- Keeps Firebase costs minimal

---

### **PRO Plan** - $6.99/month or $59.99/year (Save 29%)
**Target:** Regular organizers, small clubs

**Features:**
- ✅ **20 online tournaments per month**
- ✅ **Up to 16 players per tournament**
- ✅ **30-day tournament expiry**
- ✅ **Tournament history & export (CSV/PDF)**
- ✅ **Priority email support (24h response)**
- ✅ **Ad-free experience**
- ✅ **Custom tournament names & descriptions**
- ✅ **Advanced statistics & insights**
- ✅ **Multi-device sync (up to 3 devices)**

**Why $6.99/month?**
- Price of 1 coffee or 15 minutes of court time
- Comparable to Netflix Basic ($6.99)
- Lower than Spotify ($9.99)
- Psychological sweet spot ($5-10 range)
- Annual = $5/month (strong incentive)

**Value Proposition:**
"Less than the cost of one court rental per month"

---

### **CLUB Plan** - $19.99/month or $179.99/year (Save 25%)
**Target:** Padel clubs, tournament organizers

**Features:**
- ✅ **Unlimited online tournaments**
- ✅ **Unlimited players per tournament**
- ✅ **90-day tournament expiry**
- ✅ **Everything in PRO, plus:**
- ✅ **Club branding (logo, colors)**
- ✅ **Multiple organizer accounts (up to 5)**
- ✅ **Priority phone/chat support (2h response)**
- ✅ **Tournament templates**
- ✅ **Automated reminders & notifications**
- ✅ **Public tournament pages**
- ✅ **Sponsor logos & links**
- ✅ **Multi-device sync (unlimited)**

**Why $19.99/month?**
- B2B pricing (clubs have budgets)
- Less than 1 hour of court time
- Comparable to other club management tools ($20-50)
- Annual = $15/month (good value)

**Value Proposition:**
"Professional tournament management for less than one hour of court time"

---

## 🔒 Multi-Device Login Prevention Strategy

### Problem
Users might share one PRO account across multiple people/devices to avoid paying.

### Solution: Device Session Management

#### **Implementation Architecture**

```dart
// User Session Model
class UserSession {
  String sessionId;          // Unique session identifier
  String userId;             // User account ID
  String deviceId;           // Device fingerprint
  String deviceName;         // "iPhone 13", "Samsung Galaxy"
  DateTime lastActive;       // Last activity timestamp
  String ipAddress;          // For security
  bool isActive;             // Currently logged in
}

// Firestore Structure
/users/{userId}/sessions/{sessionId}
  - sessionId: "abc123"
  - deviceId: "device_fingerprint_hash"
  - deviceName: "iPhone 13"
  - lastActive: Timestamp
  - isActive: true
  - ipAddress: "192.168.1.1"
  - createdAt: Timestamp
```

#### **Device Limits by Plan**

| Plan | Simultaneous Devices | Total Devices | Behavior |
|------|---------------------|---------------|----------|
| FREE | 1 | 3 | Logout oldest if limit exceeded |
| PRO | 3 | 10 | Logout oldest if limit exceeded |
| CLUB | Unlimited | Unlimited | No limits |

#### **Login Flow**

```dart
Future<bool> loginWithDeviceCheck(String userId) async {
  // 1. Generate device fingerprint
  final deviceId = await _generateDeviceFingerprint();
  final deviceName = await _getDeviceName();
  
  // 2. Check user's plan
  final userPlan = await _getUserPlan(userId);
  
  // 3. Get active sessions
  final activeSessions = await _getActiveSessions(userId);
  
  // 4. Check device limit
  if (activeSessions.length >= userPlan.maxDevices) {
    // Show dialog: "Device limit reached"
    final shouldLogoutOldest = await _showDeviceLimitDialog(activeSessions);
    
    if (shouldLogoutOldest) {
      // Logout oldest device
      await _logoutDevice(activeSessions.first.sessionId);
    } else {
      return false; // User cancelled
    }
  }
  
  // 5. Create new session
  final sessionId = Uuid().v4();
  await _createSession(userId, sessionId, deviceId, deviceName);
  
  // 6. Store session locally
  await _storeSessionLocally(sessionId);
  
  return true;
}
```

#### **Session Validation (Real-time)**

```dart
// Check session validity every 5 minutes
Timer.periodic(Duration(minutes: 5), (timer) async {
  final localSessionId = await _getLocalSessionId();
  final isValid = await _validateSession(localSessionId);
  
  if (!isValid) {
    // Session invalidated (logged out from another device)
    _showLoggedOutDialog();
    _navigateToLogin();
  }
});

// Firebase listener for session changes
FirebaseFirestore.instance
  .collection('users')
  .doc(userId)
  .collection('sessions')
  .doc(sessionId)
  .snapshots()
  .listen((snapshot) {
    if (!snapshot.exists || snapshot.data()?['isActive'] == false) {
      // Session terminated
      _handleSessionTerminated();
    }
  });
```

#### **Device Management UI**

```dart
// Settings > Devices Screen
class DevicesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Active Devices')),
      body: StreamBuilder<List<UserSession>>(
        stream: _getActiveSessionsStream(),
        builder: (context, snapshot) {
          final sessions = snapshot.data ?? [];
          
          return ListView.builder(
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              final isCurrentDevice = session.sessionId == _currentSessionId;
              
              return ListTile(
                leading: Icon(_getDeviceIcon(session.deviceName)),
                title: Text(session.deviceName),
                subtitle: Text('Last active: ${_formatTime(session.lastActive)}'),
                trailing: isCurrentDevice
                  ? Chip(label: Text('This device'))
                  : IconButton(
                      icon: Icon(Icons.logout),
                      onPressed: () => _logoutDevice(session.sessionId),
                    ),
              );
            },
          );
        },
      ),
    );
  }
}
```

---

## 🎫 Server-Side Tournament Creation Limits

### Problem
Users could manipulate client-side code to bypass tournament limits.

### Solution: Firebase Cloud Functions

#### **Function: checkTournamentLimit**

```javascript
// functions/index.js
const functions = require('firebase-functions');
const admin = require('firebase-admin');

exports.checkTournamentLimit = functions.https.onCall(async (data, context) => {
  // 1. Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be logged in');
  }
  
  const userId = context.auth.uid;
  
  // 2. Get user's plan
  const userDoc = await admin.firestore().collection('users').doc(userId).get();
  const userPlan = userDoc.data()?.plan || 'free';
  
  // 3. Define limits
  const limits = {
    free: { monthly: 3, maxPlayers: 7, expiryDays: 7 },
    pro: { monthly: 20, maxPlayers: 16, expiryDays: 30 },
    club: { monthly: -1, maxPlayers: -1, expiryDays: 90 }, // -1 = unlimited
  };
  
  const limit = limits[userPlan];
  
  // 4. Count tournaments created this month
  const startOfMonth = new Date();
  startOfMonth.setDate(1);
  startOfMonth.setHours(0, 0, 0, 0);
  
  const tournamentsThisMonth = await admin.firestore()
    .collection('tournaments')
    .where('creatorId', '==', userId)
    .where('createdAt', '>=', admin.firestore.Timestamp.fromDate(startOfMonth))
    .get();
  
  const count = tournamentsThisMonth.size;
  
  // 5. Check limit
  if (limit.monthly !== -1 && count >= limit.monthly) {
    return {
      allowed: false,
      reason: 'monthly_limit_reached',
      current: count,
      limit: limit.monthly,
      plan: userPlan,
    };
  }
  
  // 6. Check player count
  const playerCount = data.playerCount || 0;
  if (limit.maxPlayers !== -1 && playerCount > limit.maxPlayers) {
    return {
      allowed: false,
      reason: 'player_limit_exceeded',
      current: playerCount,
      limit: limit.maxPlayers,
      plan: userPlan,
    };
  }
  
  // 7. Return success with limits
  return {
    allowed: true,
    limits: limit,
    usage: {
      tournaments: count,
      remaining: limit.monthly === -1 ? -1 : limit.monthly - count,
    },
  };
});
```

#### **Client-Side Integration**

```dart
// Before creating tournament
Future<bool> checkCanCreateTournament(int playerCount) async {
  try {
    final callable = FirebaseFunctions.instance.httpsCallable('checkTournamentLimit');
    final result = await callable.call({'playerCount': playerCount});
    
    final data = result.data as Map<String, dynamic>;
    
    if (!data['allowed']) {
      final reason = data['reason'];
      
      if (reason == 'monthly_limit_reached') {
        _showUpgradeDialog(
          title: 'Tournament Limit Reached',
          message: 'You\'ve created ${data['current']}/${data['limit']} tournaments this month.\n\n'
                   'Upgrade to PRO for 20 tournaments/month!',
        );
      } else if (reason == 'player_limit_exceeded') {
        _showUpgradeDialog(
          title: 'Player Limit Exceeded',
          message: 'Your plan supports up to ${data['limit']} players.\n\n'
                   'Upgrade to PRO for up to 16 players!',
        );
      }
      
      return false;
    }
    
    // Show remaining tournaments
    if (data['usage']['remaining'] != -1 && data['usage']['remaining'] <= 3) {
      _showRemainingTournamentsSnackbar(data['usage']['remaining']);
    }
    
    return true;
  } catch (e) {
    print('Error checking tournament limit: $e');
    // Fail open (allow creation) to avoid blocking users on network errors
    return true;
  }
}
```

#### **Security Rules**

```javascript
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Tournaments collection
    match /tournaments/{tournamentId} {
      // Only allow creation if user hasn't exceeded limits
      allow create: if request.auth != null 
        && request.resource.data.creatorId == request.auth.uid
        && isWithinLimits(request.auth.uid, request.resource.data);
      
      allow read: if true; // Public read
      allow update, delete: if request.auth != null 
        && resource.data.creatorId == request.auth.uid;
    }
    
    // Helper function (simplified - actual check in Cloud Function)
    function isWithinLimits(userId, tournamentData) {
      let userDoc = get(/databases/$(database)/documents/users/$(userId));
      let plan = userDoc.data.plan;
      
      // Basic validation
      return plan == 'club' 
        || (plan == 'pro' && tournamentData.players.size() <= 16)
        || (plan == 'free' && tournamentData.players.size() <= 7);
    }
  }
}
```

---

## 📊 Usage Tracking Dashboard

### User Dashboard (In-App)

```dart
class UsageDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserUsage>(
      stream: _getUserUsageStream(),
      builder: (context, snapshot) {
        final usage = snapshot.data;
        
        return Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Usage This Month', style: AppTheme.heading2),
                SizedBox(height: 16),
                
                // Tournaments
                _buildUsageRow(
                  icon: Icons.emoji_events,
                  label: 'Tournaments Created',
                  current: usage.tournamentsCreated,
                  limit: usage.tournamentLimit,
                ),
                
                // Devices
                _buildUsageRow(
                  icon: Icons.devices,
                  label: 'Active Devices',
                  current: usage.activeDevices,
                  limit: usage.deviceLimit,
                ),
                
                // Storage
                _buildUsageRow(
                  icon: Icons.storage,
                  label: 'Tournament History',
                  current: usage.storedTournaments,
                  limit: usage.storageLimit,
                ),
                
                SizedBox(height: 16),
                
                if (usage.plan == 'free')
                  ElevatedButton(
                    onPressed: () => _showUpgradeDialog(),
                    child: Text('Upgrade to PRO'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
```

---

## 🎁 Promotional Strategy

### Launch Pricing
- **First 100 users**: Lifetime 50% off ($3.49/month PRO)
- **Early adopters**: 3 months free PRO trial
- **Referral program**: 1 month free for referrer + referee

### Seasonal Promotions
- **Summer Tournament Season**: 20% off annual plans
- **Black Friday**: 40% off annual plans
- **New Year**: 2 months free on annual plans

### Club Partnerships
- Partner with local padel clubs
- Offer club-wide discounts (10-20%)
- Co-marketing opportunities

---

## 📈 Revenue Projections

### Conservative Scenario (Year 1)
- 1,000 free users
- 50 PRO users ($6.99/month) = $350/month = $4,200/year
- 5 CLUB users ($19.99/month) = $100/month = $1,200/year
- **Total: $5,400/year**

### Moderate Scenario (Year 2)
- 5,000 free users
- 250 PRO users = $1,750/month = $21,000/year
- 25 CLUB users = $500/month = $6,000/year
- **Total: $27,000/year**

### Optimistic Scenario (Year 3)
- 20,000 free users
- 1,000 PRO users = $7,000/month = $84,000/year
- 100 CLUB users = $2,000/month = $24,000/year
- **Total: $108,000/year**

### Cost Analysis
- Firebase (optimized): $50-200/month
- Cloud Functions: $20-50/month
- App Store fees (30%): Deducted automatically
- Support/maintenance: Variable
- **Net profit margin: 60-70%**

---

## ✅ Implementation Checklist

### Phase 1: Foundation (Week 1-2)
- [ ] Create user plan model in Firestore
- [ ] Implement device session management
- [ ] Add Cloud Function for tournament limits
- [ ] Create usage tracking system

### Phase 2: UI/UX (Week 3-4)
- [ ] Design pricing page
- [ ] Build upgrade flow
- [ ] Create device management screen
- [ ] Add usage dashboard

### Phase 3: Payment Integration (Week 5-6)
- [ ] Integrate Stripe/RevenueCat
- [ ] Implement subscription management
- [ ] Add receipt validation
- [ ] Test payment flows

### Phase 4: Launch (Week 7-8)
- [ ] Beta testing with 20 users
- [ ] Fix bugs and gather feedback
- [ ] Prepare marketing materials
- [ ] Launch to App Store/Play Store

---

## 🔐 Security Best Practices

1. **Never trust client-side validation**
   - Always validate limits server-side
   - Use Cloud Functions for critical checks

2. **Encrypt sensitive data**
   - Device fingerprints
   - Session tokens
   - Payment information

3. **Rate limiting**
   - Limit API calls per user
   - Prevent abuse and spam

4. **Audit logging**
   - Log all plan changes
   - Track suspicious activity
   - Monitor for account sharing

5. **Regular security reviews**
   - Update dependencies
   - Review Firebase rules
   - Penetration testing

---

## 📞 Support Strategy

### FREE Plan
- Email support (48-72h response)
- FAQ/Knowledge base
- Community forum

### PRO Plan
- Priority email support (24h response)
- In-app chat support
- Video tutorials

### CLUB Plan
- Priority phone/chat support (2h response)
- Dedicated account manager
- Custom onboarding
- Training sessions

---

## 🎯 Key Success Metrics

1. **Conversion Rate**: Free → PRO (Target: 5-10%)
2. **Churn Rate**: Monthly cancellations (Target: <5%)
3. **Lifetime Value (LTV)**: Average revenue per user
4. **Customer Acquisition Cost (CAC)**: Marketing spend per user
5. **LTV:CAC Ratio**: Should be >3:1

---

## 💡 Future Enhancements

1. **Team/Organization Plans**
   - Multiple clubs under one account
   - Centralized billing
   - Usage analytics across clubs

2. **API Access**
   - Allow third-party integrations
   - Webhook notifications
   - Custom tournament widgets

3. **White-Label Solution**
   - Fully branded apps for large clubs
   - Custom domain
   - Premium pricing ($99-299/month)

4. **Tournament Marketplace**
   - Public tournament directory
   - Registration & payment processing
   - Commission-based revenue (5-10%)
