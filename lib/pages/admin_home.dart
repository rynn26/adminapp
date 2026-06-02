import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'doc_page.dart';
import 'profile_page.dart';
import 'upload_page.dart';
import 'status_tracker_page.dart';
import 'user_management_page.dart';
import 'activity_log_page.dart';
import 'package:adminapp/services/remote/supabase_service.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    // Always fetch the latest profile when AdminHome initializes
    await SupabaseService.getCurrentProfile();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = SupabaseService.currentUserProfile;
    final role = profile?.role ?? 'staff';

    // Build pages and destinations dynamically
    final pages = <Widget>[const DashboardPage()];
    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: "Dashboard",
      ),
    ];

    // Documents (Common)
    pages.add(const DocumentsPage());
    destinations.add(const NavigationDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: "Dokumen",
    ));

    // Upload (Common)
    pages.add(const UploadPage());
    destinations.add(const NavigationDestination(
      icon: Icon(Icons.cloud_upload_outlined),
      selectedIcon: Icon(Icons.cloud_upload),
      label: "Upload",
    ));


    // Profile (Common)
    pages.add(const ProfilePage());
    destinations.add(const NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: "Profil",
    ));

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _selectedIndex >= pages.length ? 0 : _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorColor: const Color(0xFF2F5FD0).withOpacity(0.1),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2F5FD0),
                    );
                  }
                  return const TextStyle(fontSize: 12, color: Colors.grey);
                }),
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return const IconThemeData(color: Color(0xFF2F5FD0), size: 26);
                  }
                  return const IconThemeData(color: Colors.grey, size: 26);
                }),

              ),
              child: NavigationBar(
                height: 60,
                backgroundColor: Colors.white,
                elevation: 0,
                selectedIndex: _selectedIndex >= pages.length ? 0 : _selectedIndex,
                onDestinationSelected: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                destinations: destinations,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileIcon(bool isSelected) {
    final profile = SupabaseService.currentUserProfile;
    final initial = (profile?.fullName != null && profile!.fullName.isNotEmpty) 
        ? profile.fullName.substring(0, 1).toUpperCase() 
        : 'U';

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? const Color(0xFF2F5FD0) : Colors.transparent,
          width: 2,
        ),
      ),
      padding: const EdgeInsets.all(2),
      child: CircleAvatar(
        radius: 12,
        backgroundColor: const Color(0xFF2F5FD0),
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }



}
