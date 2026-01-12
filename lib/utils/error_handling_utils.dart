
class ErrorHandlingUtils {
  /// Maps FirebaseAuth error codes to user-friendly messages
  static String getFriendlyAuthError(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return 'No account found with this email. Please sign up first.';
      case 'wrong-password':
        return 'Incorrect password. Please try again or reset your password.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'email-already-in-use':
        return 'An account already exists with this email. Please sign in instead.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled. Please contact support.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'credential-already-in-use':
        return 'This account is already linked to another user.';
      case 'invalid-credential':
        return 'Link expired or invalid. Please try again.';
      default:
        // Return null or empty to indicate using the raw message or a generic fallback
        return 'Authentication failed ($errorCode). Please try again.';
    }
  }

  /// Handles Google Sign-In specific errors
  static String getFriendlyGoogleError(String errorString) {
    if (errorString.contains('sign_in_failed')) {
      return 'Google Sign-In failed. Please checking your internet connection.';
    } else if (errorString.contains('network_error')) {
      return 'Network error. Please check your internet connection.';
    } else if (errorString.contains('12500')) {
      return 'Google Sign-In configuration error (12500). Please contact support.';
    } else if (errorString.contains('10')) {
      return 'Google Sign-In developer error (10). Please contact support.';
    } else {
      return 'Google Sign-In error. Please try again.';
    }
  }
}
