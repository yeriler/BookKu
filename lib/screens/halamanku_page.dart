import 'package:flutter/material.dart';

class HalamankuPage extends StatefulWidget {
  final Map<String, dynamic> story;

  const HalamankuPage({super.key, required this.story});

  @override
  State<HalamankuPage> createState() => _HalamankuPageState();
}

class _HalamankuPageState extends State<HalamankuPage> {
  late PageController controller;
  int currentChapter = 0;

  @override
  void initState() {
    super.initState();
    controller = PageController();
  }

  // ================== MENU BAB ==================
  void openChapterMenu() {
    final chapters = widget.story["chapters"] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withOpacity(0.2),
      builder: (context) {
        return FractionallySizedBox(
          widthFactor: 0.75,
          alignment: Alignment.centerRight,
          child: Container(
            height: double.infinity,
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Daftar Bab",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Divider(),

                Expanded(
                  child: ListView.builder(
                    itemCount: chapters.length,
                    itemBuilder: (_, index) {
                      final chapter = chapters[index];

                      return ListTile(
                        title: Text(chapter["title"] ?? "Bab ${index + 1}"),
                        onTap: () {
                          Navigator.pop(context);
                          controller.jumpToPage(index);
                          setState(() => currentChapter = index);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapters = widget.story["chapters"] ?? [];

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.black,
        title: Text(
          widget.story["title"] ?? "Buku",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        actions: [
          IconButton(icon: Icon(Icons.menu), onPressed: openChapterMenu),
        ],
      ),

      // ======================== HALAMAN BACA ========================
      body: chapters.isEmpty
          ? Center(
              child: Text(
                "Belum ada bab.",
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : PageView.builder(
              controller: controller,
              onPageChanged: (i) => setState(() => currentChapter = i),
              itemCount: chapters.length,
              itemBuilder: (context, index) {
                final chapter = chapters[index];
                final title = chapter["title"] ?? "Bab ${index + 1}";
                final text = chapter["content"] ?? "";

                return SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 20),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.6,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
