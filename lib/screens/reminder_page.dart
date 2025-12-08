import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bookku_fix/utils/notification_service.dart';
import 'package:vibration/vibration.dart';

class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  bool isActive = false;
  TimeOfDay selectedTime = TimeOfDay.now();
  int repeatCount = 1;
  String ringtone = "Default";
  bool vibrate = false;

  final AudioPlayer _player = AudioPlayer();

  List<String> ringtoneList = ["Default", "Alarm 1", "Alarm 2", "Alarm 3"];

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  // --------------------------
  // LOAD SETTINGS
  // --------------------------
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      isActive = prefs.getBool("reminder_active") ?? false;
      vibrate = prefs.getBool("reminder_vibrate") ?? false;
      repeatCount = prefs.getInt("reminder_repeat") ?? 1;
      ringtone = prefs.getString("reminder_ringtone") ?? "Default";

      int hour = prefs.getInt("reminder_hour") ?? TimeOfDay.now().hour;
      int minute = prefs.getInt("reminder_minute") ?? TimeOfDay.now().minute;
      selectedTime = TimeOfDay(hour: hour, minute: minute);
    });
  }

  // --------------------------
  // SAVE SETTINGS + NOTIF
  // --------------------------
  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    prefs.setBool("reminder_active", isActive);
    prefs.setInt("reminder_hour", selectedTime.hour);
    prefs.setInt("reminder_minute", selectedTime.minute);
    prefs.setInt("reminder_repeat", repeatCount);
    prefs.setString("reminder_ringtone", ringtone);
    prefs.setBool("reminder_vibrate", vibrate);

    if (isActive) {
      await NotificationService.scheduleDaily(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      );
    } else {
      await NotificationService.cancel();
    }

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Pengaturan disimpan")));
    }
  }

  Future<void> pickTime() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (time != null) {
      setState(() => selectedTime = time);
      saveSettings();
    }
  }

  // --------------------------
  // TEST RINGTONE
  // --------------------------
  void testRingtone() {
    String file = "1.mp3";

    if (ringtone == "Alarm 1") file = "1.mp3";
    if (ringtone == "Alarm 2") file = "2.mp3";
    if (ringtone == "Alarm 3") file = "3.mp3";

    _player.play(AssetSource(file));
  }

  void testVibration() async {
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 300);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Aktifkan pengingat harian"),
        actions: [
          Switch(
            value: isActive,
            onChanged: (val) {
              setState(() => isActive = val);
              saveSettings();
            },
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Time Picker
          GestureDetector(
            onTap: pickTime,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black26),
              ),
              child: Center(
                child: Text(
                  "${selectedTime.hour.toString().padLeft(2, '0')} : ${selectedTime.minute.toString().padLeft(2, '0')}",
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Repeat
          buildDropdown(
            title: "Ulangi",
            value: repeatCount,
            items: List.generate(5, (i) => i + 1),
            onChanged: (val) {
              setState(() => repeatCount = val!);
              saveSettings();
            },
          ),

          // Ringtone
          buildDropdown(
            title: "Nada Dering",
            value: ringtone,
            items: ringtoneList,
            onChanged: (val) {
              setState(() => ringtone = val!);
              testRingtone();
              saveSettings();
            },
          ),

          // Vibration
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Getar", style: TextStyle(fontSize: 16)),
              Switch(
                value: vibrate,
                onChanged: (val) {
                  setState(() => vibrate = val);
                  if (val) testVibration();
                  saveSettings();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------
  // DROPDOWN GENERATOR
  // --------------------------
  Widget buildDropdown<T>({
    required String title,
    required T value,
    required List<T> items,
    required Function(T?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.black26)),
          ),
          child: DropdownButton<T>(
            isExpanded: true,
            value: value,
            underline: const SizedBox(),
            items: items
                .map(
                  (e) =>
                      DropdownMenuItem<T>(value: e, child: Text(e.toString())),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
