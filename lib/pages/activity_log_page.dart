import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';

class ActivityLogPage extends StatefulWidget {
  const ActivityLogPage({super.key});

  @override
  State<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends State<ActivityLogPage> {
  late Future<List<ActivityLog>> _logsFuture;

  @override
  void initState() {
    super.initState();
    _logsFuture = SupabaseService.getActivityLogs();
  }

  void _refresh() {
    setState(() {
      _logsFuture = SupabaseService.getActivityLogs();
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
        title: const Text('Log Aktivitas Audit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<ActivityLog>>(
        future: _logsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal Memuat Log: ${snapshot.error}'));
          }

          final logs = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: logs.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 80, color: Colors.grey),
                            SizedBox(height: 16),
                            Text("Belum ada aktivitas tercatat", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                    itemCount: logs.length,
                    itemBuilder: (context, index) => _buildLogCard(logs[index]),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildLogCard(ActivityLog log) {
    IconData icon;
    Color color;
    
    switch (log.action) {
      case 'Upload': icon = Icons.upload_file; color = Colors.blue; break;
      case 'Approve': icon = Icons.check_circle; color = Colors.green; break;
      case 'Reject': icon = Icons.cancel; color = Colors.red; break;
      case 'Edit': icon = Icons.edit; color = Colors.orange; break;
      case 'Hapus': icon = Icons.delete_forever; color = Colors.red.shade900; break;
      default: icon = Icons.info; color = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(log.action, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
                      Text(log.timestamp, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(log.details, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  const SizedBox(height: 4),
                  if (log.userId != null)
                     Text('Oleh User ID: ${log.userId}', style: const TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
