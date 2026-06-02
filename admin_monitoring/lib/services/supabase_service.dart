import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_profile.dart';
import '../core/config/env_config.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
    );
  }

  static Future<List<AppProfile>> getAllProfiles() async {
    final response = await client
        .from('profiles')
        .select()
        .order('full_name');
    
    final List<Map<String, dynamic>> data =
        List<Map<String, dynamic>>.from(response);
    return data.map((d) => AppProfile.fromJson(d)).toList();
  }
}
