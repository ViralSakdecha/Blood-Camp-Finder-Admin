// lib/utils/dialogs.dart
import 'package:flutter/material.dart';

// A helper function for delete confirmation used across screens
void confirmDelete(BuildContext context, String itemType, String id, Future<void> Function(String) deleteFunction) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text('Confirm Delete'),
        content: Text('Are you sure you want to delete this $itemType?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              deleteFunction(id).catchError((e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('Error deleting $itemType: $e'),
                  backgroundColor: Colors.red,
                ));
              });
              Navigator.of(context).pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      );
    },
  );
}