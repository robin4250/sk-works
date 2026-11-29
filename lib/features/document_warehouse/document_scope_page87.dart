import 'package:flutter/material.dart';
import 'document_warehouse_help87.dart';
import 'document_warehouse_repository87.dart';

/// Removing the child subtree disposes pending text controllers and images.
class DocumentScopePage87 extends StatefulWidget {
  const DocumentScopePage87({
    super.key,
    required this.repository,
    required this.child,
  });
  final DocumentWarehouseRepository87 repository;
  final Widget child;
  @override
  State<DocumentScopePage87> createState() => _DocumentScopePage87State();
}

class _DocumentScopePage87State extends State<DocumentScopePage87> {
  bool _invalid = false;
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_check);
    _check();
  }

  void _check() {
    try {
      widget.repository.requireCurrent();
    } catch (_) {
      if (mounted) setState(() => _invalid = true);
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _invalid
      ? Scaffold(
          appBar: AppBar(
            title: Text(warehouseText87('開き直してください', 'Reopen this page')),
          ),
        )
      : widget.child;
}
