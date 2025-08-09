// lib/screens/bloodbanks_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/blood_bank_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/dialogs.dart';
import 'package:blood_bank_admin/utils/locations.dart';
import 'package:blood_bank_admin/utils/validators.dart';
import 'package:blood_bank_admin/widgets/blood_checkboxes.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart'; // <-- IMPORT
import 'map_picker_screen.dart'; // <-- IMPORT

class BloodBanksScreen extends StatefulWidget {
  const BloodBanksScreen({super.key});

  @override
  State<BloodBanksScreen> createState() => _BloodBanksScreenState();
}

class _BloodBanksScreenState extends State<BloodBanksScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String? _selectedStateFilter;

  @override
  Widget build(BuildContext context) {
    // ... (Main screen build method remains the same)
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Blood Banks'),
      ),
      body: StreamBuilder<List<BloodBankModel>>(
        stream: _firestoreService.getBloodBanks(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No blood banks found.'));
          }

          final bloodBanks = snapshot.data!;
          final states = ['All', ...bloodBanks.map((b) => b.state).where((s) => s.isNotEmpty).toSet().toList()];
          final filteredBanks = _selectedStateFilter == null
              ? bloodBanks
              : bloodBanks.where((bank) => bank.state == _selectedStateFilter).toList();

          return Column(
            children: [
              _buildFilterBar(states),
              if (filteredBanks.isEmpty)
                const Expanded(
                    child: Center(child: Text('No blood banks found for this state.'))
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: filteredBanks.length,
                    itemBuilder: (context, index) {
                      final bank = filteredBanks[index];
                      return Card(
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: bank.isBloodCamp ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                            child: Icon(
                              bank.isBloodCamp ? Icons.campaign_outlined : Icons.local_hospital_outlined,
                              color: bank.isBloodCamp ? Colors.orange : Colors.green,
                            ),
                          ),
                          title: Text(bank.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${bank.city}, ${bank.state}', style: TextStyle(color: Colors.grey.shade600)),
                          childrenPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            _buildDetailRow(Icons.location_on_outlined, 'Address', bank.address),
                            _buildDetailRow(Icons.phone_outlined, 'Phone', bank.phone),
                            _buildDetailRow(Icons.access_time_outlined, 'Hours', bank.hoursActive),
                            _buildDetailRow(Icons.bloodtype_outlined, 'Needs', bank.bloodRequired.join(', ')),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                  onPressed: () => _showEditBloodBankDialog(context, bank, _firestoreService),
                                ),
                                TextButton.icon(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  label: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  onPressed: () => confirmDelete(context, 'blood bank', bank.id, _firestoreService.removeBloodBank),
                                ),
                              ],
                            )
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditBloodBankDialog(context, null, _firestoreService),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFilterBar(List<String> states) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: DropdownButtonFormField<String>(
        value: _selectedStateFilter ?? 'All',
        decoration: const InputDecoration(
          labelText: 'Filter by State',
          prefixIcon: Icon(Icons.filter_list),
        ),
        onChanged: (String? newValue) {
          setState(() {
            _selectedStateFilter = (newValue == 'All') ? null : newValue;
          });
        },
        items: states.map<DropdownMenuItem<String>>((String value) {
          return DropdownMenuItem<String>(value: value, child: Text(value));
        }).toList(),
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

  void _showEditBloodBankDialog(BuildContext context, BloodBankModel? bank, FirestoreService service) {
    showDialog(
      context: context,
      builder: (dialogContext) => EditBloodBankDialog(bank: bank, service: service),
    );
  }
}

// --- DIALOG WIDGET UPDATED WITH MAP PICKER ---
class EditBloodBankDialog extends StatefulWidget {
  final BloodBankModel? bank;
  final FirestoreService service;

  const EditBloodBankDialog({super.key, this.bank, required this.service});

  @override
  State<EditBloodBankDialog> createState() => _EditBloodBankDialogState();
}

class _EditBloodBankDialogState extends State<EditBloodBankDialog> {
  final _formKey = GlobalKey<FormState>();
  bool get isEditing => widget.bank != null;

  late TextEditingController nameController;
  late TextEditingController addressController;
  late TextEditingController phoneController;
  late TextEditingController organizedByController;
  late TextEditingController manualCityController;

  // LatLng state
  LatLng? _selectedLocation;

  String? selectedState;
  String? selectedCity;
  List<String> citiesForSelectedState = [];
  bool showManualCityInput = false;
  List<String> selectedBloodGroups = [];
  DateTime? startDate;
  DateTime? endDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  @override
  void initState() {
    super.initState();
    final phone = widget.bank?.phone ?? '';
    nameController = TextEditingController(text: widget.bank?.name ?? '');
    addressController = TextEditingController(text: widget.bank?.address ?? '');
    phoneController = TextEditingController(text: phone.startsWith('+91') ? phone.substring(3) : phone);
    organizedByController = TextEditingController(text: widget.bank?.organizedBy ?? '');
    manualCityController = TextEditingController();

    if (widget.bank != null) {
      _selectedLocation = LatLng(widget.bank!.latitude, widget.bank!.longitude);
    }

    selectedBloodGroups = List<String>.from(widget.bank?.bloodRequired ?? []);
    startDate = widget.bank?.startDate;
    endDate = widget.bank?.endDate;

    if (isEditing) {
      selectedState = widget.bank!.state;
      if (indianStatesAndCities.containsKey(selectedState)) {
        citiesForSelectedState = indianStatesAndCities[selectedState]!;
        if (citiesForSelectedState.contains(widget.bank!.city)) {
          selectedCity = widget.bank!.city;
        } else {
          selectedCity = 'Other';
          showManualCityInput = true;
          manualCityController.text = widget.bank!.city;
        }
      }

      if (widget.bank!.hoursActive.contains('-')) {
        final parts = widget.bank!.hoursActive.split(' - ');
        if (parts.length == 2) {
          try {
            startTime = TimeOfDay.fromDateTime(DateFormat.jm().parse(parts[0]));
            endTime = TimeOfDay.fromDateTime(DateFormat.jm().parse(parts[1]));
          } catch (e) {/* ignore */}
        }
      }
    }
  }

  void _onSave() {
    if (_formKey.currentState!.validate()) {
      if (_selectedLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please pin a location on the map.'), backgroundColor: Colors.red));
        return;
      }
      // ... (other validations remain the same)

      String hoursActive = '';
      if (startTime != null && endTime != null) {
        final now = DateTime.now();
        final startDateTime = DateTime(now.year, now.month, now.day, startTime!.hour, startTime!.minute);
        final endDateTime = DateTime(now.year, now.month, now.day, endTime!.hour, endTime!.minute);
        hoursActive = '${DateFormat.jm().format(startDateTime)} - ${DateFormat.jm().format(endDateTime)}';
      }

      final newBank = BloodBankModel(
        id: widget.bank?.id ?? '',
        name: nameController.text,
        address: addressController.text,
        city: showManualCityInput ? manualCityController.text : selectedCity!,
        state: selectedState!,
        phone: '+91${phoneController.text}',
        hoursActive: hoursActive,
        bloodRequired: selectedBloodGroups,
        organizedBy: organizedByController.text,
        isBloodCamp: widget.bank?.isBloodCamp ?? false,
        startDate: startDate ?? DateTime.now(),
        endDate: endDate ?? DateTime.now(),
        latitude: _selectedLocation!.latitude,
        longitude: _selectedLocation!.longitude,
      );

      if (isEditing) {
        widget.service.updateBloodBank(newBank);
      } else {
        widget.service.addBloodBank(newBank);
      }
      Navigator.pop(context);
    }
  }


  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing ? 'Edit Blood Bank' : 'Add Blood Bank'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: DefaultTabController(
        length: 3,
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              children: [
                const TabBar(
                  tabs: [
                    Tab(text: 'Basic Info'),
                    Tab(text: 'Location'),
                    Tab(text: 'Camp Details'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildBasicInfoTab(),
                      _buildLocationTab(),
                      _buildCampDetailsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _onSave, child: const Text('Save')),
      ],
    );
  }

  Widget _buildBasicInfoTab() {
    // ... (This tab's code remains the same)
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(
        children: [
          TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Name'), validator: Validators.validateName),
          const SizedBox(height: 16),
          TextFormField(controller: organizedByController, decoration: const InputDecoration(labelText: 'Organized By'), validator: Validators.validateOrganizer),
          const SizedBox(height: 16),
          TextFormField(
            controller: phoneController,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixText: '+91 ',
            ),
            validator: Validators.validateIndianPhoneNumber,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),
        ],
      ),
    );
  }

  // --- THIS TAB IS UPDATED ---
  Widget _buildLocationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            value: selectedState,
            decoration: const InputDecoration(labelText: 'State'),
            items: indianStatesAndCities.keys.map((String state) => DropdownMenuItem<String>(value: state, child: Text(state))).toList(),
            onChanged: (String? newValue) {
              setState(() {
                selectedState = newValue;
                selectedCity = null;
                showManualCityInput = false;
                citiesForSelectedState = (newValue != null) ? indianStatesAndCities[newValue]! : [];
              });
            },
            validator: (value) => Validators.validateGeneric(value, 'State'),
          ),
          const SizedBox(height: 16),
          if (selectedState != null)
            DropdownButtonFormField<String>(
              value: selectedCity,
              decoration: const InputDecoration(labelText: 'City'),
              items: [...citiesForSelectedState, 'Other'].map((String city) => DropdownMenuItem<String>(value: city, child: Text(city))).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  selectedCity = newValue;
                  showManualCityInput = (newValue == 'Other');
                });
              },
              validator: (value) => Validators.validateGeneric(value, 'City'),
            ),
          if (showManualCityInput) ...[
            const SizedBox(height: 16),
            TextFormField(controller: manualCityController, decoration: const InputDecoration(labelText: 'Enter City Name'), validator: (value) => Validators.validateGeneric(value, 'City Name')),
          ],
          const SizedBox(height: 16),
          TextFormField(controller: addressController, decoration: const InputDecoration(labelText: 'Full Address'), validator: (value) => Validators.validateGeneric(value, 'Address')),
          const SizedBox(height: 24),
          // --- NEW MAP PICKER BUTTON ---
          if (_selectedLocation != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Pinned: ${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.map_outlined),
              label: Text(_selectedLocation == null ? 'Pin Location on Map' : 'Change Pinned Location'),
              onPressed: () async {
                final result = await Navigator.of(context).push<LatLng>(
                  MaterialPageRoute(
                    builder: (context) => MapPickerScreen(
                      // Default to a central location in India if no location is set
                      initialLocation: _selectedLocation ?? const LatLng(20.5937, 78.9629),
                    ),
                  ),
                );

                if (result != null) {
                  setState(() {
                    _selectedLocation = result;
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampDetailsTab() {
    // ... (This tab's code remains the same)
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(
        children: [
          BloodRequiredCheckboxes(
            initialSelection: selectedBloodGroups,
            onSelectionChanged: (selection) {
              selectedBloodGroups = selection;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: TextEditingController(text: startDate != null ? DateFormat('dd/MM/yyyy').format(startDate!) : ''),
                  decoration: const InputDecoration(labelText: 'Start Date', prefixIcon: Icon(Icons.calendar_today)),
                  readOnly: true,
                  onTap: () async {
                    DateTime? picked = await showDatePicker(context: context, initialDate: startDate ?? DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime(2101));
                    if (picked != null) setState(() => startDate = picked);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: TextEditingController(text: endDate != null ? DateFormat('dd/MM/yyyy').format(endDate!) : ''),
                  decoration: const InputDecoration(labelText: 'End Date', prefixIcon: Icon(Icons.calendar_today)),
                  readOnly: true,
                  onTap: () async {
                    DateTime? picked = await showDatePicker(context: context, initialDate: endDate ?? startDate ?? DateTime.now(), firstDate: startDate ?? DateTime.now(), lastDate: DateTime(2101));
                    if (picked != null) setState(() => endDate = picked);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: TextEditingController(text: startTime?.format(context)),
                  decoration: const InputDecoration(labelText: 'Start Time', prefixIcon: Icon(Icons.access_time)),
                  readOnly: true,
                  onTap: () async {
                    TimeOfDay? picked = await showTimePicker(context: context, initialTime: startTime ?? TimeOfDay.now());
                    if (picked != null) setState(() => startTime = picked);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: TextEditingController(text: endTime?.format(context)),
                  decoration: const InputDecoration(labelText: 'End Time', prefixIcon: Icon(Icons.access_time)),
                  readOnly: true,
                  onTap: () async {
                    TimeOfDay? picked = await showTimePicker(context: context, initialTime: endTime ?? TimeOfDay.now());
                    if (picked != null) setState(() => endTime = picked);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}