import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  late Future<List<AppProfile>> _profilesFuture;

  @override
  void initState() {
    super.initState();
    _profilesFuture = SupabaseService.getAllProfiles();
  }

  void _refresh() {
    setState(() {
      _profilesFuture = SupabaseService.getAllProfiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Access is now universal for registered users


    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        elevation: 0,
        title: const Text('Manajemen User', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<AppProfile>>(
        future: _profilesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal Memuat Data: ${snapshot.error}'));
          }

          final profiles = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              itemCount: profiles.length,
              itemBuilder: (context, index) => _buildUserCard(profiles[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserCard(AppProfile profile) {
    final isMe = profile.id == SupabaseService.currentUser?.id;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.blue,

          child: Text(profile.email[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
        ),
        title: Text(profile.email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _getRoleColor(profile.role).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _getRoleDisplayName(profile.role),
                style: TextStyle(
                  fontSize: 10, 
                  fontWeight: FontWeight.bold, 
                  color: _getRoleColor(profile.role)
                ),
              ),
            ),
            if (isMe) ...[
              const SizedBox(width: 8),
              const Text("(Anda)", style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey)),
            ],
          ],
        ),
        trailing: null,

      ),
    );
  }

  String _getRoleDisplayName(String role) {
    if (role == 'super_admin') return "SUPER ADMIN";
    if (role == 'admin') return "ADMINISTRATOR";
    if (role == 'staff') return "KARYAWAN";
    return role.toUpperCase().replaceAll('_', ' ');
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'super_admin': return Colors.blue;
      case 'admin': return Colors.orange;
      case 'staff': return Colors.green;
      default: return Colors.grey;
    }
  }
}

