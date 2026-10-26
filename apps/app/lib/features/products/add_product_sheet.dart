import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_select.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import 'product_actions.dart';

/// « Ajouter un produit »: three short steps — name, category, price and description; its options and their values; the starting
/// stock of each variant. The real photos are added on the product's page, once it exists.
Future<void> addProduct(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final id = await showCodSheet<String>(context, title: l.productSheetTitle, builder: (_) => const _ProductForm());
  if (id != null && context.mounted) openProduct(context, id);
}

const _newCategory = '';
const _maxOptions = 2;

class _ProductForm extends ConsumerStatefulWidget {
  const _ProductForm();

  @override
  ConsumerState<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<_ProductForm> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _newCategoryName = TextEditingController();

  /// Step 1 (0), 2 (1), 3 (2).
  int _step = 0;

  /// The category picked; [_newCategory] = create one with [_newCategoryName].
  String? _categoryId;
  int _optionCount = 0;
  final _optionNames = [TextEditingController(), TextEditingController()];
  final _valueInputs = [TextEditingController(), TextEditingController()];
  final _values = <List<String>>[[], []];
  final _stocks = <String, TextEditingController>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [_name, _price, _description, _newCategoryName, ..._optionNames, ..._valueInputs, ..._stocks.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Category> get _categories => [for (final c in ref.read(categoriesProvider).value ?? const <Category>[]) if (c.active) c];

  bool get _creatingCategory => _categories.isEmpty || _categoryId == _newCategory;

  /// The category the list shows: the one picked, else the first.
  String? get _pickedCategory => _categoryId ?? _categories.firstOrNull?.id;

  void _toast(String text) => ref.read(codToastProvider.notifier).show(CodToastData(text));

  List<String> get _names => [for (var i = 0; i < _optionCount; i++) _optionNames[i].text.trim()];

  List<List<String>> get _optionValues => [for (var i = 0; i < _optionCount; i++) _values[i]];

  /// The labels of the variants that will exist, in creation order.
  List<String> get _labels => [for (final combo in optionCombinations(_optionValues)) combo.join(' · ')];

  void _next() {
    final l = AppLocalizations.of(context);
    if (_step == 0) {
      final price = int.tryParse(_price.text.trim());
      final hasCategory = _creatingCategory ? _newCategoryName.text.trim().isNotEmpty : _pickedCategory != null;
      if (_name.text.trim().isEmpty || price == null || price <= 0 || !hasCategory) return _toast(l.productSheetInvalid);
    } else if (_step == 1) {
      final names = _names;
      if (names.any((n) => n.isEmpty) || {...names}.length != names.length || _optionValues.any((v) => v.isEmpty)) return _toast(l.productSheetOptionsInvalid);
      // The stock fields follow the variants that will exist.
      final labels = _labels;
      for (final label in labels) {
        _stocks.putIfAbsent(label, () => TextEditingController(text: '0'));
      }
      for (final stale in _stocks.keys.where((k) => !labels.contains(k)).toList()) {
        _stocks.remove(stale)!.dispose();
      }
    }
    setState(() => _step++);
  }

  void _addValue(int option) {
    final value = _valueInputs[option].text.trim();
    if (value.isEmpty || _values[option].any((v) => v.toLowerCase() == value.toLowerCase())) return;
    setState(() => _values[option].add(value));
    _valueInputs[option].clear();
  }

  Future<void> _create() async {
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final repository = ref.read(catalogRepositoryProvider);
      // A new category typed with the name of an existing one is that one.
      final typed = _newCategoryName.text.trim();
      final existing = _creatingCategory ? _categories.where((c) => c.name == typed).firstOrNull : null;
      final created = _creatingCategory && existing == null ? await repository.createCategory(name: typed) : null;
      final categoryId = created?.id ?? existing?.id ?? _pickedCategory!;
      final Product product;
      try {
        product = await repository.createProduct(
        name: _name.text,
        categoryId: categoryId,
        price: int.parse(_price.text.trim()),
        description: _description.text,
        optionNames: _names,
        optionValues: _optionValues,
        stocks: {for (final MapEntry(:key, :value) in _stocks.entries) key: int.tryParse(value.text.trim()) ?? 0},
        );
      } on Object {
        // The category made for this product stays only with it.
        if (created != null) await repository.deleteCategory(created.id);
        rethrow;
      }
      if (!mounted) return;
      Navigator.of(context).pop(product.id);
      _toast(l.toastProductCreated);
    } on CategoryNameTakenException {
      _toast(l.categoryNameTaken);
    } on Object {
      _toast(l.saveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final last = _step == 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.productSheetStep(_step + 1, 3), style: CodText.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space3),
        switch (_step) {
          0 => _stepOne(l),
          1 => _stepTwo(l),
          _ => _stepThree(l),
        },
        const SizedBox(height: CodSpace.space3),
        Row(
          spacing: CodSpace.space3,
          children: [
            if (_step > 0) Expanded(child: CodButton(label: l.productSheetBack, variant: CodButtonVariant.outline, size: CodButtonSize.large, onPressed: _saving ? null : () => setState(() => _step--))),
            Expanded(
              child: CodButton(label: last ? l.productSheetCreate : l.productSheetNext, size: CodButtonSize.large, loading: _saving, onPressed: last ? _create : _next),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stepOne(AppLocalizations l) {
    final categories = _categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.productName, controller: _name, maxLength: productNameMax),
        const SizedBox(height: CodSpace.space3),
        if (categories.isNotEmpty) ...[
          CodSelect<String>(
            label: l.productCategory,
            value: _pickedCategory!,
            options: [...categories.map((c) => c.id), _newCategory],
            optionLabel: (id) => id == _newCategory ? l.productCategoryNew : categories.firstWhere((c) => c.id == id).name,
            onChanged: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: CodSpace.space3),
        ],
        if (_creatingCategory) ...[
          CodTextField(label: l.productCategoryNewName, controller: _newCategoryName, maxLength: categoryNameMax),
          const SizedBox(height: CodSpace.space3),
        ],
        CodTextField(label: l.productPrice, controller: _price, suffix: l.unitDh, keyboardType: TextInputType.number),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.productDescription, controller: _description, multiline: true),
      ],
    );
  }

  Widget _stepTwo(AppLocalizations l) {
    final suggestions = [l.optionSuggestColor, l.optionSuggestSize, l.optionSuggestVolume, l.optionSuggestCapacity, l.optionSuggestFinish, l.optionSuggestModel];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodChoiceField(
          label: l.productOptionsQuestion,
          chips: [
            for (final (count, label) in [(0, l.productOptionsChoiceNone), (1, l.productOptionsChoiceOne), (2, l.productOptionsChoiceTwo)])
              CodChip(label: label, selected: _optionCount == count, onTap: () => setState(() => _optionCount = count)),
          ],
        ),
        const SizedBox(height: CodChoiceField.gapAfter),
        for (var i = 0; i < _optionCount && i < _maxOptions; i++) ...[
          CodTextField(label: l.productOptionName(i + 1), placeholder: l.productOptionNameHint, controller: _optionNames[i], maxLength: optionNameMax, onChanged: (_) => setState(() {})),
          CodChipWrap(
            children: [
              for (final suggestion in suggestions)
                CodChip(label: suggestion, onTap: () => setState(() => _optionNames[i].text = suggestion), selected: _optionNames[i].text.trim() == suggestion),
            ],
          ),
          const SizedBox(height: CodSpace.space2),
          Text(l.productOptionValues(_optionNames[i].text.trim()), style: CodText.label.copyWith(color: context.cod.text)),
          CodChipWrap(
            children: [
              for (final value in _values[i]) CodChip(label: value, onTap: null, onRemove: () => setState(() => _values[i].remove(value)), removeLabel: l.productOptionValueRemove(value)),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space2,
            children: [
              Expanded(
                child: CodTextField(semanticLabel: l.productOptionValues(_optionNames[i].text.trim()), placeholder: l.productOptionValuePlaceholder, controller: _valueInputs[i], maxLength: optionValueMax, onSubmitted: (_) => _addValue(i)),
              ),
              CodButton(label: l.productOptionValueAdd, variant: CodButtonVariant.outline, onPressed: () => _addValue(i)),
            ],
          ),
          const SizedBox(height: CodSpace.space3),
        ],
      ],
    );
  }

  Widget _stepThree(AppLocalizations l) {
    final c = context.cod;
    final labels = _labels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.productSheetCombos(labels.length), style: CodText.label.copyWith(color: c.text)),
        const SizedBox(height: CodSpace.space2),
        Text(l.productSheetStockTitle, style: CodText.caption.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space2),
        for (final label in labels) ...[
          CodTextField(
            semanticLabel: l.productSheetStockLabel(label.isEmpty ? l.productSheetSingleVariant : label),
            label: label.isEmpty ? l.productSheetSingleVariant : label,
            controller: _stocks[label],
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: CodSpace.space2),
        ],
        Text(l.productSheetPhotoLater, style: CodText.caption.copyWith(color: c.textMuted)),
      ],
    );
  }
}
