import 'package:flutter/material.dart';

class FeedbackScreen extends StatelessWidget {
  const FeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Pesan dan Kesan",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Color(0xFFFB6F92),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      backgroundColor: Colors.grey[100],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white,
                child: Icon(
                  Icons.school_outlined,
                  size: 40,
                  color: Color(0xFFFB6F92),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Pemrograman Aplikasi Mobile",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 24),
            _buildFeedbackCard(
              title: " Kesan",
              color: Color(0xFFFB6F92),
              icon: Icons.lightbulb_outline_rounded,
              text:
                  "mata kuliah yang paling berkesan dan akan saya ingat sampai kapanpun, karena coding tanpa batas waktu tidur",
            ),
            const SizedBox(height: 20),
            _buildFeedbackCard(
              title: " Pesan",
              color: Colors.red,
              icon: Icons.task_alt_rounded,
              text:
                  "Semoga ke depannya mata kuliah Pemrograman Aplikasi Mobile bisa terus mempertahankan ciri khasnya yang membuat mahasiswa jadi lebih mandiri dalam mencari ilmu.",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCard({
    required String title,
    required Color color,
    required IconData icon,
    required String text,
  }) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: Colors.grey[200],
            indent: 16,
            endIndent: 16,
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                height: 1.6,
                color: Colors.black87,
              ),
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}
