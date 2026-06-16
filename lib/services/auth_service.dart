import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../models/app_user.dart';
import '../models/coin_transaction.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  fb_auth.User? get firebaseUser => _auth.currentUser;
  String? get uid => _auth.currentUser?.uid;

  Stream<fb_auth.User?> authStateChanges() => _auth.authStateChanges();
  Stream<fb_auth.User?> idTokenChanges() => _auth.idTokenChanges();

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  Stream<AppUser?> watchCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _users.doc(user.uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromDoc(doc);
    });
  }

  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _users.doc(user.uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  Stream<List<AppUser>> watchAllUsers() {
    return _users.orderBy('email').snapshots().map(
          (snapshot) => snapshot.docs.map(AppUser.fromDoc).toList(),
        );
  }

  Stream<List<CoinTransaction>> watchCurrentUserTransactions() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(const []);
    return watchUserTransactions(user.uid);
  }

  Stream<List<CoinTransaction>> watchUserTransactions(String uid) {
    return _users
        .doc(uid)
        .collection('coin_transactions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(CoinTransaction.fromDoc).toList());
  }

  Future<void> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (credential.user?.emailVerified == true) {
      await syncEmailVerificationStatus();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) throw Exception('Không tạo được tài khoản.');
    await user.updateDisplayName(name.trim());

    final appUser = AppUser(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
      role: 'user',
      coins: 0,
      emailVerified: user.emailVerified,
    );

    await _users.doc(user.uid).set(appUser.toMap());
    await user.sendEmailVerification();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) throw Exception('Vui lòng nhập email.');
    await _auth.sendPasswordResetEmail(email: normalizedEmail);
  }

  Future<void> changePassword(String newPassword) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn cần đăng nhập.');
    if (newPassword.trim().length < 6) throw Exception('Mật khẩu mới phải có ít nhất 6 ký tự.');
    await user.updatePassword(newPassword.trim());
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn cần đăng nhập.');
    await user.sendEmailVerification();
  }

  Future<bool> syncEmailVerificationStatus() async {
    final oldUser = _auth.currentUser;
    if (oldUser == null) return false;
    await oldUser.reload();
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.getIdToken(true);
    final verified = user.emailVerified;
    await _users.doc(user.uid).set({
      'emailVerified': verified,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return verified;
  }

  Future<void> addCoins(int amount) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Bạn cần đăng nhập.');
    if (amount <= 0) throw Exception('Số xu nạp phải lớn hơn 0.');

    final userRef = _users.doc(user.uid);
    final transRef = userRef.collection('coin_transactions').doc();

    await _db.runTransaction((transaction) async {
      transaction.update(userRef, {'coins': FieldValue.increment(amount)});
      transaction.set(transRef, {
        'type': 'topup',
        'amount': amount,
        'note': 'Nạp $amount Xu',
        'actorUid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> updateUserRole({required String uid, required String role}) async {
    final actor = _auth.currentUser;
    if (actor == null) throw Exception('Bạn cần đăng nhập.');
    if (role != 'user' && role != 'admin') throw Exception('Vai trò không hợp lệ.');
    if (actor.uid == uid && role != 'admin') {
      throw Exception('Không nên tự hạ quyền admin của chính mình trong app. Hãy thao tác trên Firebase Console nếu cần.');
    }
    await _users.doc(uid).update({
      'role': role,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> adjustUserCoins({
    required String uid,
    required int amount,
    required String note,
  }) async {
    final actor = _auth.currentUser;
    if (actor == null) throw Exception('Bạn cần đăng nhập.');
    if (amount == 0) throw Exception('Số xu điều chỉnh phải khác 0.');

    final userRef = _users.doc(uid);
    final transRef = userRef.collection('coin_transactions').doc();

    await _db.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      if (!userSnap.exists) throw Exception('Không tìm thấy người dùng.');
      final currentCoins = (userSnap.data()?['coins'] as num?)?.toInt() ?? 0;
      final nextCoins = currentCoins + amount;
      if (nextCoins < 0) throw Exception('Không thể trừ quá số xu hiện có.');
      transaction.update(userRef, {
        'coins': nextCoins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(transRef, {
        'type': 'admin_adjust',
        'amount': amount,
        'note': note.trim().isEmpty ? 'Admin điều chỉnh xu' : note.trim(),
        'actorUid': actor.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  String friendlyAuthError(Object error) {
    final text = error.toString();
    if (text.contains('invalid-email')) return 'Email không hợp lệ.';
    if (text.contains('user-not-found') || text.contains('wrong-password') || text.contains('invalid-credential')) {
      return 'Email hoặc mật khẩu không đúng.';
    }
    if (text.contains('email-already-in-use')) return 'Email này đã được đăng ký.';
    if (text.contains('weak-password')) return 'Mật khẩu quá yếu. Hãy dùng ít nhất 6 ký tự.';
    if (text.contains('network-request-failed')) return 'Không có kết nối mạng.';
    if (text.contains('requires-recent-login')) return 'Thao tác nhạy cảm cần đăng nhập lại rồi thử tiếp.';
    if (text.contains('too-many-requests')) return 'Bạn thao tác quá nhiều lần. Hãy thử lại sau.';
    if (text.contains('permission-denied')) return 'Bạn không có quyền thực hiện thao tác này.';
    return 'Có lỗi xảy ra: $text';
  }
}
