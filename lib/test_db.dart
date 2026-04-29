import 'package:supabase/supabase.dart';

void main() async {
  final client = SupabaseClient(
    'https://cnyzcdinxaftmacrpkqx.supabase.co',
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNueXpjZGlueGFmdG1hY3Jwa3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjM4OTMyMTcsImV4cCI6MjA3OTQ2OTIxN30.6hd_MK4wMS2KBqUHp88UunIQm6JBMWv9N-nV9amiwlY',
  );
  
  final c = await client.from('Clothes').select().limit(1);
  final s = await client.from('Shoes').select().limit(1);
  final h = await client.from('Hair').select().limit(1);
  
  print('Clothes keys: ${c.isNotEmpty ? c.first.keys.toList() : "empty"}');
  print('Shoes keys: ${s.isNotEmpty ? s.first.keys.toList() : "empty"}');
  print('Hair keys: ${h.isNotEmpty ? h.first.keys.toList() : "empty"}');
}
