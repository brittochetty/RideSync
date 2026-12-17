import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/profile_repository_impl.dart';
import '../data/profile_state.dart';
import '../domain/profile_repository.dart';

/// StateNotifier managing rider profile fetching, updating, and validation.
class ProfileController extends StateNotifier<ProfileState> {
  final IProfileRepository _repository;

  ProfileController(this._repository) : super(const ProfileState());

  /// Loads profile from backend.
  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repository.fetchProfile();
      state = state.copyWith(profile: profile, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Saves updated profile details to backend.
  Future<bool> saveProfile(RiderProfileData updated) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await _repository.updateProfile(updated);
      state = state.copyWith(profile: saved, isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }
}

/// Riverpod provider for [ProfileController].
final profileProvider =
    StateNotifierProvider<ProfileController, ProfileState>((ref) {
  final repo = ref.watch(profileRepositoryProvider);
  return ProfileController(repo);
});
