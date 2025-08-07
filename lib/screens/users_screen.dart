// lib/screens/users_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/user_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/dialogs.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String? _selectedBloodGroup;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Users'),
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: _firestoreService.getUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          final users = snapshot.data!;
          final filteredUsers = _selectedBloodGroup == null
              ? users
              : users.where((user) => user.bloodGroup == _selectedBloodGroup).toList();

          return Column(
            children: [
              _buildFilterBar(),
              if (filteredUsers.isEmpty)
                const Expanded(
                    child: Center(child: Text('No users found for this filter.'))
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];
                      return Card(
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                            child: Text(
                              user.bloodGroup,
                              style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(user.email, style: TextStyle(color: Colors.grey.shade600)),
                          childrenPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            _buildDetailRow(Icons.phone_outlined, 'Phone', user.phone),
                            _buildDetailRow(Icons.transgender_outlined, 'Gender', user.gender),
                            _buildDetailRow(Icons.home_outlined, 'Address', user.address),
                            _buildDetailRow(Icons.cake_outlined, 'Date of Birth', DateFormat.yMMMd().format(user.dob)),
                            _buildDetailRow(Icons.event_available_outlined, 'Joined', DateFormat.yMMMd().format(user.createdAt)),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                  onPressed: () => _showEditUserDialog(context, user, _firestoreService),
                                ),
                                TextButton.icon(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  label: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  onPressed: () => confirmDelete(context, 'user', user.id, _firestoreService.removeUser),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ).animate().fade(duration: 400.ms, delay: (100 * index).ms).slideY(begin: 0.2);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: DropdownButtonFormField<String>(
        value: _selectedBloodGroup,
        decoration: const InputDecoration(
          labelText: 'Filter by Blood Group',
          prefixIcon: Icon(Icons.filter_list),
        ),
        hint: const Text('All Blood Groups'),
        onChanged: (String? newValue) {
          setState(() {
            _selectedBloodGroup = (newValue == 'All') ? null : newValue;
          });
        },
        items: <String>['All', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
            .map<DropdownMenuItem<String>>((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
            .toList(),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text('$title: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade800))),
        ],
      ),
    );
  }

  void _showEditUserDialog(BuildContext context, UserModel user, FirestoreService service) {
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    final bloodGroupController = TextEditingController(text: user.bloodGroup);
    final addressController = TextEditingController(text: user.address);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit User'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
                const SizedBox(height: 16),
                TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 16),
                TextField(controller: bloodGroupController, decoration: const InputDecoration(labelText: 'Blood Group')),
                const SizedBox(height: 16),
                TextField(controller: addressController, decoration: const InputDecoration(labelText: 'Address')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                user.name = nameController.text;
                user.phone = phoneController.text;
                user.bloodGroup = bloodGroupController.text;
                user.address = addressController.text;
                service.updateUser(user);
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
