import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hayaa_main/core/Utils/local_store.dart';
import '../../../models/room_model.dart';
import '../../rooms/view/room_view.dart';

class VerticalRoomsListItem extends StatelessWidget {
  const VerticalRoomsListItem({super.key, required this.screenHight, required this.screenWidth, required this.roomModel, required this.index});
  final double screenHight;
  final double screenWidth;
  final RoomModels roomModel;
  final int index;

  Future<void> _openRoom(BuildContext context) async {
    try {
      final store = LocalStore.instance;
      final user = await store.currentUser();
      if (user == null) throw StateError('سجّل الدخول أولاً');
      final uid = user['uid']?.toString() ?? '';
      if (uid.isEmpty) throw StateError('معرّف الحساب المحلي غير صالح');
      final room = await store.getRoom(roomModel.doc);
      if (room == null) throw StateError('الغرفة غير موجودة على هذا الجهاز');
      final isHost = room['owner_uid']?.toString() == uid;
      await store.joinRoom(roomModel.doc, uid, role: isHost ? 'owner' : 'member');
      await store.setUserRoom(uid, roomModel.doc);
      if (!context.mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoomView(roomModel.doc, isHost, uid, user['name']?.toString() ?? '')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر دخول الغرفة: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = roomModel.photo;
    final ImageProvider<Object> image = path.isNotEmpty && File(path).existsSync()
        ? FileImage(File(path)) as ImageProvider<Object>
        : const AssetImage('assets/images/room.png') as ImageProvider<Object>;
    return Padding(padding: const EdgeInsets.all(6), child: GestureDetector(
      onTap: () => _openRoom(context),
      child: Container(
        decoration: BoxDecoration(image: DecorationImage(image: image, fit: BoxFit.cover), color: Colors.amber, borderRadius: const BorderRadius.all(Radius.circular(10))),
        height: screenHight * 0.12, width: screenWidth * 0.42,
      ),
    ));
  }
}