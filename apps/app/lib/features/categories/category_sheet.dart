import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

/// « Nouvelle catégorie », or « Modifier la catégorie » when [category] is given: a name and a short description. An empty
/// category can also be deleted from here.
Future<void> showCategorySheet(BuildContext context, {Category? category}) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: category == null ? l.categorySheetNew : l.categorySheetEdit, builder: (_) => _CategoryForm(category: category));
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.category});

  final Category? category;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late final _description = TextEditingController(text: widget.category?.description ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final name = _name.text.trim();
    if (name.isEmpty) return toast.show(CodToastData(l.categoryInvalid));
    final repository = ref.read(catalogRepositoryProvider);
    final category = widget.category;
    // One request at a time: a second tap would meet the name of the first.
    if (_busy) return;
    _busy = true;
    try {
      if (category == null) {
        await repository.createCategory(name: name, description: _description.text);
      } else {
        await repository.saveCategory(category.copyWith(name: name, description: _description.text));
      }
    } on CategoryNameTakenException {
      _busy = false;
      return toast.show(CodToastData(l.categoryNameTaken));
    } on Object {
      _busy = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    toast.show(CodToastData(category == null ? l.toastCategoryCreated(name) : l.toastCategorySaved));
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final category = widget.category!;
    if (_busy) return;
    _busy = true;
    try {
      await ref.read(catalogRepositoryProvider).deleteCategory(category.id);
    } on CategoryNotEmptyException {
      _busy = false;
      toast.show(CodToastData(l.categoryNotEmpty));
      return;
    } on Object {
      _busy = false;
      toast.show(CodToastData(l.saveFailed));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    toast.show(CodToastData(l.toastCategoryDeleted(category.name)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.categoryName, placeholder: l.categoryNamePlaceholder, controller: _name, maxLength: categoryNameMax),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.categoryDescription, controller: _description, multiline: true, maxLength: 300),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: widget.category == null ? l.categoryCreate : l.categorySave, size: CodButtonSize.large, onPressed: _save),
        if (widget.category != null) ...[
          const SizedBox(height: CodSpace.space2),
          CodButton(label: l.categoryDelete, variant: CodButtonVariant.dangerGhost, size: CodButtonSize.large, onPressed: _delete),
        ],
      ],
    );
  }
}
