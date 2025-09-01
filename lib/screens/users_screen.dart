// lib/screens/users_screen.dart
import 'package:blood_bank_admin/utils/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/user_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/dialogs.dart';
import 'package:blood_bank_admin/utils/validators.dart';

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

          Widget listWidget = Expanded(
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
                      // vvv ADD THESE TWO LINES vvv
                      _buildDetailRow(Icons.location_city_outlined, 'City', user.city),
                      _buildDetailRow(Icons.public_outlined, 'State', user.state),
                      // ^^^ ADD THESE TWO LINES ^^^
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
                );
              },
            ),
          );

          if (!AppAnimationState.hasUsersAnimated) {
            AppAnimationState.hasUsersAnimated = true;
            listWidget = listWidget.animate().fade(duration: 500.ms).slideY(begin: 0.2);
          }

          return Column(
            children: [
              _buildFilterBar(),
              if (filteredUsers.isEmpty)
                const Expanded(
                    child: Center(child: Text('No users found for this filter.'))
                )
              else
                listWidget,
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
    showDialog(
      context: context,
      builder: (context) {
        return EditUserDialog(user: user, service: service);
      },
    );
  }
}

class EditUserDialog extends StatefulWidget {
  final UserModel user;
  final FirestoreService service;

  const EditUserDialog({super.key, required this.user, required this.service});

  @override
  State<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController phoneController;
  late TextEditingController addressController;
  late TextEditingController cityController; // <-- ADD THIS LINE
  late TextEditingController stateController; // <-- ADD THIS LINE
  late String? selectedBloodGroup;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.user.name);
    phoneController = TextEditingController(text: widget.user.phone);
    addressController = TextEditingController(text: widget.user.address);
    cityController = TextEditingController(text: widget.user.city);   // <-- ADD THIS LINE
    stateController = TextEditingController(text: widget.user.state); // <-- ADD THIS LINE
    selectedBloodGroup = widget.user.bloodGroup;
  }

  void _onSave() {
    if (_formKey.currentState!.validate()) {
      widget.user.name = nameController.text;
      widget.user.phone = phoneController.text;
      widget.user.bloodGroup = selectedBloodGroup!;
      widget.user.address = addressController.text;
      widget.user.city = cityController.text;     // <-- ADD THIS LINE
      widget.user.state = stateController.text;   // <-- ADD THIS LINE
      widget.service.updateUser(widget.user);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit User'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) => Validators.validateGeneric(value, 'Name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone'),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: Validators.validateIndianPhoneNumber,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedBloodGroup,
                decoration: const InputDecoration(labelText: 'Blood Group'),
                items: <String>['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                    .map<DropdownMenuItem<String>>((String value) =>
                    DropdownMenuItem<String>(value: value, child: Text(value)))
                    .toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    selectedBloodGroup = newValue;
                  });
                },
                validator: (value) => Validators.validateGeneric(value, 'Blood Group'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (value) => Validators.validateGeneric(value, 'Address'),
              ),
              const SizedBox(height: 16), // <-- ADD THIS SECTION
              TextFormField(
                controller: cityController,
                decoration: const InputDecoration(labelText: 'City'),
                validator: (value) => Validators.validateGeneric(value, 'City'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: stateController,
                decoration: const InputDecoration(labelText: 'State'),
                validator: (value) => Validators.validateGeneric(value, 'State'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _onSave,
          child: const Text('Save'),
        ),
      ],
    );
  }
}