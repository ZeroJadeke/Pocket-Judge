import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:pocket_judge/card_search/card_search_viewmodel.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/preferences_state.dart';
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
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ItemScrollController();
    _textController = TextEditingController();
    _searchFocusNode.addListener(_handleSearchFocusChanged);

    final initialSearch = widget.initialSearch;
    if (initialSearch != null && initialSearch.isNotEmpty) {
      _textController.text = initialSearch;
      _search(
        initialSearch,
        Provider.of<SearchViewModel>(context, listen: false),
      );
    }
  }

  void _handleSearchFocusChanged() {
    if (!mounted) {
      return;
    }
    setState(() {
      _isSearchFocused = _searchFocusNode.hasFocus;
    });
  }

  Future<void> _search(String? value, SearchViewModel viewModel) async {
    final preferences = context.read<PreferencesState>();
    await viewModel.search(value);
    final card = viewModel.directlySearchedCard(value);
    if (card != null) {
      await preferences.recordRecentCardSearch(card.name);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _searchFocusNode
      ..removeListener(_handleSearchFocusChanged)
      ..dispose();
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

    Future<void> reset(String? value) async {
      final search = _search(value, _viewModel);
      for (final exp in _expansibleMap.values) {
        exp.collapse();
      }
      await search;
    }

    final searchBar = CustomSearchBar(
      textController: _textController,
      focusNode: _searchFocusNode,
      onChanged: onSearchTextChanged,
      onSubmitted: reset,
      onClear: clearSearch,
    );

    final filteredCards = context.select<SearchViewModel, List<CardModel>?>(
      (vm) => vm.cards,
    );
    final recentCardSearches = context
        .select<PreferencesState, List<RecentCardSearch>>(
          (preferences) => preferences.recentCardSearches,
        );
    final animationsEnabled = context.select<PreferencesState, bool>(
      (preferences) => preferences.areAnimationsEnabled,
    );
    final showRecentCardSearches =
        _isSearchFocused &&
        _textController.text.isEmpty &&
        recentCardSearches.isNotEmpty;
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (filteredCards != null && _viewModel.searchString.isNotEmpty)
              Text(
                '${_viewModel.cards?.length} results for ${_viewModel.searchString}',
              )
            else
              MarkdownBody(
                data: _viewModel.searchSyntax,
                styleSheet: MarkdownStyleSheet.fromTheme(context.theme)
                    .copyWith(
                      code: TextStyle(color: context.colorScheme.secondary),
                    ),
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
              final controller = _expansibleMap.putIfAbsent(index, () {
                final newController = ExpansibleController();
                newController.addListener(() {
                  _scrollController?.jumpTo(index: index);
                });
                return newController;
              });
              return CardWidget(
                model: filteredCards[index],
                expansibleController: controller,
                onTap: () {
                  final card = filteredCards[index];
                  context.read<PreferencesState>().recordRecentCardSearch(
                    card.name,
                  );
                },
              );
            },
          ),
        ),
      );
    }

    final recentSearchMenu = showRecentCardSearches
        ? Material(
            elevation: 8,
            color: context.theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                      child: Text(
                        'Recently searched cards',
                        style: context.textTheme.titleMedium,
                      ),
                    ),
                    for (final recent in recentCardSearches)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        title: Text(
                          recent.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.north_west, color: accentOrange),
                            IconButton(
                              tooltip:
                                  'Remove ${recent.name} from recent searches',
                              icon: const Icon(Icons.close),
                              color: accentOrange,
                              onPressed: () {
                                context
                                    .read<PreferencesState>()
                                    .removeRecentCardSearch(recent.name);
                              },
                            ),
                          ],
                        ),
                        onTap: () {
                          final query = 'name:"${recent.name}"';
                          _textController.text = query;
                          reset(query);
                        },
                      ),
                  ],
                ),
              ),
            ),
          )
        : const SizedBox.shrink();
    body = Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: animationsEnabled
              ? AnimatedSize(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: recentSearchMenu,
                )
              : recentSearchMenu,
        ),
      ],
    );

    return AppWrapper(
      title: widget.title,
      searchBar: searchBar,
      fab: returnButton,
      extendBodyBehindFab: returnButton != null,
      body: body,
    );
  }
}
