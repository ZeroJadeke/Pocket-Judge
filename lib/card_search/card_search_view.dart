import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:pocket_judge/card_search/card_search_viewmodel.dart';
import 'package:pocket_judge/widgets/app_wrapper.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../utils/extensions/context_extensions.dart';
import '../widgets/search_bar.dart';
import 'card.dart' hide Text;
import 'card_widget.dart';

class CardSearchView extends StatefulWidget {
  const CardSearchView({
    super.key,
    required this.title,
    this.initialSearch,
    this.backToRuleNumber,
  });

  final String title;
  final String? initialSearch;
  final String? backToRuleNumber;

  @override
  State<CardSearchView> createState() => _CardSearchViewState();
}

class _CardSearchViewState extends State<CardSearchView> {
  late ItemScrollController? _scrollController;
  late TextEditingController _textController;

  late SearchViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _scrollController = ItemScrollController();
    _textController = TextEditingController();

    final initialSearch = widget.initialSearch;
    if (initialSearch != null && initialSearch.isNotEmpty) {
      _textController.text = initialSearch;
      Provider.of<SearchViewModel>(
        context,
        listen: false,
      ).search(initialSearch);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    for (final item in _expansibleMap.values) {
      item.dispose();
    }
    _viewModel.reset();
    super.dispose();
  }

  final Map<int, ExpansibleController> _expansibleMap = {};

  @override
  Widget build(BuildContext context) {
    _viewModel = Provider.of<SearchViewModel>(context, listen: true);

    Future clearSearch() async {
      _textController.clear();
      await _viewModel.search(null);
    }

    // this is janky as hell and *cannot* be the correct way to handle this?
    onSearchTextChanged(value) {
      setState(() {
        final currentCaratOffset = _textController.selection.baseOffset;

        _textController.text = value;

        final newCaratOffset = currentCaratOffset < value.length
            ? currentCaratOffset
            : value.length;
        _textController.selection = TextSelection.fromPosition(
          TextPosition(offset: newCaratOffset >= 0 ? newCaratOffset : 0),
        );
      });
    }

    reset(String? value) {
      _viewModel.search(value);
      for (final exp in _expansibleMap.values) {
        exp.collapse();
      }
    }

    final searchBar = CustomSearchBar(
      textController: _textController,
      onChanged: onSearchTextChanged,
      onSubmitted: reset,
      onClear: clearSearch,
    );

    final filteredCards = context.select<SearchViewModel, List<CardModel>?>(
      (vm) => vm.cards,
    );
    final backToRuleNumber = widget.backToRuleNumber;
    final returnButton = backToRuleNumber == null
        ? null
        : FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).pop(),
            backgroundColor: context.colorScheme.inversePrimary,
            label: Row(
              children: [
                FittedBox(
                  child: Text(
                    'Go back to $backToRuleNumber',
                    style: context.textTheme.bodyMedium!.copyWith(
                      color: context.colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  Icons.navigate_before,
                  color: context.colorScheme.secondary,
                ),
              ],
            ),
          );
    Widget body;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (filteredCards?.length == 1) {
        _expansibleMap[0]?.expand();
      }
    });

    if (filteredCards?.isEmpty ?? true) {
      body = SingleChildScrollView(
        padding: EdgeInsets.only(bottom: returnButton == null ? 0 : 96),
        child: Column(
          children: [
            if (filteredCards != null && _viewModel.searchString.isNotEmpty)
              Text(
                '${_viewModel.cards?.length} results for ${_viewModel.searchString}',
              ),
            MarkdownBody(
              data: _viewModel.searchSyntax,
              styleSheet: MarkdownStyleSheet.fromTheme(
                context.theme,
              ).copyWith(code: TextStyle(color: context.colorScheme.secondary)),
            ),
          ],
        ),
      );
    } else {
      body = Padding(
        padding: EdgeInsetsGeometry.only(top: 7),
        child: Padding(
          padding: EdgeInsetsGeometry.only(top: 7),
          child: ScrollablePositionedList.separated(
            padding: EdgeInsets.only(bottom: returnButton == null ? 0 : 96),
            itemScrollController: _scrollController,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemCount: filteredCards!.length,
            itemBuilder: (context, index) {
              _expansibleMap[index] ??= ExpansibleController();
              _expansibleMap[index]!.addListener(() {
                _scrollController?.jumpTo(index: index);
              });
              return CardWidget(
                model: filteredCards[index],
                expansibleController: _expansibleMap[index]!,
              );
            },
          ),
        ),
      );
    }

    return AppWrapper(
      title: widget.title,
      searchBar: searchBar,
      fab: returnButton,
      extendBodyBehindFab: returnButton != null,
      body: body,
    );
  }
}
