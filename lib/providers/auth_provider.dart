import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../models/doctor_model.dart';
import '../services/firebase_service.dart';
import '../services/firestore_service.dart';

// Firebase Services Providers
final firebaseAuthProvider = Provider<FirebaseAuth?>((ref) {
  try {
    return FirebaseService.auth;
  } catch (e) {
    return null;
  }
});
final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());

// Auth State Provider
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<UserModel?>>((ref) {
  return AuthNotifier(
    auth: ref.watch(firebaseAuthProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

class AuthNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final FirebaseAuth? _auth;
  final FirestoreService _firestoreService;

  AuthNotifier({
    required FirebaseAuth? auth,
    required FirestoreService firestoreService,
  })  : _auth = auth,
        _firestoreService = firestoreService,
        super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    final auth = _auth;
    if (auth == null) {
      state = const AsyncValue.data(null);
      return;
    }
    auth.authStateChanges().listen((User? firebaseUser) async {
      if (firebaseUser == null) {
        state = const AsyncValue.data(null);
      } else {
        await fetchUserProfile(firebaseUser.uid);
      }
    });
  }

  Future<void> fetchUserProfile(String uid) async {
    state = const AsyncValue.loading();
    try {
      final user = await _firestoreService.getUserProfile(uid);
      if (user != null) {
        state = AsyncValue.data(user);
        
        // Auto-heal missing doctor profile to ensure they show up in patients list
        if (user.role == 'doctor') {
          try {
            final docProfile = await _firestoreService.getDoctorProfile(uid);
            if (docProfile == null) {
              final newDocProfile = DoctorModel(
                doctorId: uid,
                name: user.name.isNotEmpty ? user.name : 'Dr. Ahmed Khan',
                specialty: 'General Physician',
                qualification: 'MBBS, FCPS',
                experienceYears: 5,
                consultationFee: 1000.0,
                rating: 4.5,
                totalReviews: 0,
                availableSlots: [
                  DateTime.now().add(const Duration(days: 1)).copyWith(hour: 9, minute: 0, second: 0, millisecond: 0).toIso8601String(),
                  DateTime.now().add(const Duration(days: 1)).copyWith(hour: 10, minute: 0, second: 0, millisecond: 0).toIso8601String(),
                  DateTime.now().add(const Duration(days: 1)).copyWith(hour: 11, minute: 0, second: 0, millisecond: 0).toIso8601String(),
                ],
                gender: user.gender.isNotEmpty ? user.gender : 'Male',
                profilePic: user.profilePic.isNotEmpty ? user.profilePic : 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200',
              );
              await _firestoreService.saveDoctorProfile(newDocProfile);
            }
          } catch (e) {
            // Log error but don't block user profile load
            debugPrint("Failed to auto-heal doctor profile: $e");
          }
        }
      } else {
        // Logged in but profile doesn't exist yet (in onboarding flow)
        state = AsyncValue.data(UserModel(
          uid: uid,
          role: 'patient',
          name: '',
          email: _auth?.currentUser?.email ?? '',
          phone: _auth?.currentUser?.phoneNumber ?? '',
          profilePic: '',
          city: '',
          age: 0,
          gender: '',
          isSubscriptionActive: false,
        ));
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> signIn(String email, String password) async {
    final auth = _auth;
    if (auth == null) {
      throw Exception("Authentication service is unavailable (Firebase not initialized)");
    }
    state = const AsyncValue.loading();
    try {
      final userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await fetchUserProfile(userCredential.user!.uid);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<UserModel> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    required String phone,
    required int age,
    required String gender,
    required String city,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw Exception("Authentication service is unavailable (Firebase not initialized)");
    }
    state = const AsyncValue.loading();
    try {
      final userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final newUser = UserModel(
        uid: userCredential.user!.uid,
        role: role,
        name: name,
        email: email,
        phone: phone,
        profilePic: 'https://images.unsplash.com/photo-1537368910025-700350fe46c7?auto=format&fit=crop&q=80&w=200',
        city: city,
        age: age,
        gender: gender,
        isSubscriptionActive: false,
      );

      await _firestoreService.saveUserProfile(newUser);
      state = AsyncValue.data(newUser);
      return newUser;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> updateProfile(UserModel updatedUser) async {
    state = const AsyncValue.loading();
    try {
      await _firestoreService.saveUserProfile(updatedUser);
      state = AsyncValue.data(updatedUser);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> toggleSubscription(bool isActive) async {
    final currentUser = state.value;
    if (currentUser == null) return;
    final updatedUser = currentUser.copyWith(isSubscriptionActive: isActive);
    await updateProfile(updatedUser);
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) {
      state = const AsyncValue.data(null);
      return;
    }
    state = const AsyncValue.loading();
    try {
      await auth.signOut();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  // Virtual Mock Sign-in for immediate sandbox testing without real Firebase configurations
  void forceSignInMockUser(String role) {
    final mockUser = UserModel(
      uid: 'mock_uid_123',
      role: role,
      name: role == 'doctor' ? 'Dr. Ahmed Khan' : 'Syed Zain',
      email: role == 'doctor' ? 'doctor@test.com' : 'patient@test.com',
      phone: '+923001234567',
      profilePic: role == 'doctor'
          ? 'https://images.unsplash.com/photo-1622253692010-333f2da6031d?auto=format&fit=crop&q=80&w=200'
          : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=200',
      city: 'Karachi',
      age: role == 'doctor' ? 42 : 28,
      gender: 'Male',
      isSubscriptionActive: false,
    );
    state = AsyncValue.data(mockUser);
  }
}
