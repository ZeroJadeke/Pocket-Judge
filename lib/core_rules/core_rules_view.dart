import 'package:flutter/material.dart' hide Stack;
import 'package:localstorage/localstorage.dart';
import 'package:pocket_judge/card_search/card_search_view.dart';
import 'package:pocket_judge/preferences_state.dart';
import 'package:pocket_judge/utils/exit_confirmation.dart';
import 'package:pocket_judge/utils/extensions/context_extensions.dart';
import 'package:pocket_judge/widgets/app_wrapper.dart';
import 'package:pocket_judge/widgets/search_bar.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../utils/extensions/list_extensions.dart';
import '../widgets/rule.dart';
import '../widgets/stack.dart';
import 'core_rules_viewmodel.dart';
import 'rule.dart';

class CoreRulesView extends StatefulWidget {
  const CoreRulesView({super.key, required this.title});

  final String title;

  @override
  State<CoreRulesView> createState() => _CoreRulesViewState();
}

class _CoreRulesViewState extends State<CoreRulesView> {
  final _textController = TextEditingController();
  final _history = Stack<String>();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  late CoreRulesViewModel _viewModel;
  late String? _firstVisibleRuleNumber;
  late List<RuleModel>? _filteredRules;
  String? _highlightedRuleNumber;
  String? _highlightedRuleSearchQuery;
  int _highlightAnimationKey = 0;

  @override
  void initState() {
    super.initState();

    _itemPositionsListener.itemPositions.addListener(() {
      final positions = _itemPositionsListener.itemPositions.value;
      if (positions.isNotEmpty) {
        final index = positions
            .where((position) => position.itemTrailingEdge > 0)
            .reduce(
              (min, position) => position.itemLeadingEdge < min.itemLeadingEdge
                  ? position
                  : min,
            )
            .index;
        _firstVisibleRuleNumber = _filteredRules?.tryGet(index)?.number;
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _viewModel.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _viewModel = Provider.of<CoreRulesViewModel>(context, listen: true);
    final scrollController = ItemScrollController();
    final ruleToJumpTo = 'RuleToJumpTo';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final jump = localStorage.getItem(ruleToJumpTo);
      if (jump == null || jump.isEmpty) {
        return;
      }
      localStorage.setItem(ruleToJumpTo, '');
      scrollController.jumpTo(index: _viewModel.lookup[jump] ?? 0);
    });

    clearSearch() {
      _textController.clear();
      _viewModel.search(null);
    }

    void search(String? value) {
      if (_highlightedRuleNumber != null) {
        setState(() {
          _highlightedRuleNumber = null;
          _highlightedRuleSearchQuery = null;
        });
      }
      _viewModel.search(value);
    }

    final searchBar = CustomSearchBar(
      textController: _textController,
      onChanged: search,
      onSubmitted: _viewModel.search,
      onClear: clearSearch,
    );

    void linkCallback(
      String originatingRuleNumber,
      String destinationRuleNumber,
    ) {
      if (_textController.text.trim().isNotEmpty) {
        setState(() {
          _highlightedRuleNumber = destinationRuleNumber;
          _highlightedRuleSearchQuery = _textController.text.trim();
          _highlightAnimationKey++;
        });
      }
      clearSearch();
      localStorage.setItem(ruleToJumpTo, destinationRuleNumber);
      if (originatingRuleNumber != destinationRuleNumber) {
        _history.push(originatingRuleNumber);
      } else if (_firstVisibleRuleNumber != null) {
        _history.push(_firstVisibleRuleNumber!);
      }
    }

    void cardLinkCallback(String originatingRuleNumber, String cardName) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CardSearchView(
            title: 'Card Search',
            initialSearch: 'name:"$cardName"',
            backToRuleNumber: originatingRuleNumber,
          ),
        ),
      );
    }

    _filteredRules = context.select<CoreRulesViewModel, List<RuleModel>>(
      (vm) => vm.rules,
    );
    final highlightSearchMatches = context.select<PreferencesState, bool>(
      (preferences) => preferences.isSearchHighlightEnabled,
    );
    final animationsEnabled = context.select<PreferencesState, bool>(
      (preferences) => preferences.areAnimationsEnabled,
    );
    final isCoreRulesFormattingEnabled = context.select<PreferencesState, bool>(
      (preferences) => preferences.isCoreRulesFormattingEnabled,
    );

    void jump() {
      final jump = _history.pop();
      scrollController.jumpTo(index: _viewModel.lookup[jump] ?? 0);
      setState(() {});
    }

    Widget? fab;
    if (_history.isNotEmpty) {
      fab = FloatingActionButton.extended(
        onPressed: jump,
        backgroundColor: context.colorScheme.inversePrimary,
        label: Row(
          children: [
            FittedBox(
              child: Text(
                'Go back to ${_history.peek}',
                style: context.textTheme.bodyMedium!.copyWith(
                  color: context.colorScheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Icon(Icons.navigate_before, color: context.colorScheme.secondary),
          ],
        ),
      );
    }

    final indexList = context
        .select<CoreRulesViewModel, List<CoreRulesIndexEntry>>(
          (vm) => vm.indexMap,
        );

    Widget indexEntry(CoreRulesIndexEntry item) {
      return InkWell(
        onTap: () {
          clearSearch();
          scrollController.jumpTo(index: item.lookup);
          Navigator.pop(context);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                item.number,
                style: context.textTheme.bodyMedium!.copyWith(
                  color: context.colorScheme.secondary,
                ),
              ),
            ),
            Expanded(
              flex: 10,
              child: Padding(
                padding: EdgeInsetsGeometry.only(left: 10),
                child: Text(
                  item.text,
                  style: context.textTheme.bodyMedium!.copyWith(
                    color: context.colorScheme.secondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final indexDrawer = Drawer(
      child: Padding(
        padding: MediaQuery.of(context).viewPadding,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 15, bottom: 1),
              child: Text('RULES INDEX', style: context.textTheme.titleLarge),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ListView(
                  padding: MediaQuery.of(context).viewPadding,
                  children: [
                    for (final item in indexList)
                      if (item.parentNumber == null)
                        if (indexList.any(
                          (child) => child.parentNumber == item.number,
                        ))
                          ExpansionTile(
                            shape: BoxBorder.fromLTRB(),
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              '${item.number} ${item.text}',
                              style: context.textTheme.titleMedium,
                            ),
                            children: [
                              for (final child in indexList)
                                if (child.parentNumber == item.number)
                                  indexEntry(child),
                            ],
                          )
                        else
                          indexEntry(item),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop) {
          return;
        }
        if (_history.isNotEmpty) {
          final jump = _history.pop();
          scrollController.jumpTo(index: _viewModel.lookup[jump] ?? 0);
        } else {
          clearSearch();
          requestAppExit(context);
        }
      },
      child: AppWrapper(
        title: widget.title,
        searchBar: searchBar,
        endDrawer: indexDrawer,
        fab: fab,
        extendBodyBehindFab: true,
        handleSystemBack: false,
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: ScrollablePositionedList.builder(
                itemPositionsListener: _itemPositionsListener,
                itemScrollController: scrollController,
                padding: EdgeInsets.only(bottom: fab == null ? 0 : 96),
                itemCount: _filteredRules!.length,
                itemBuilder: (context, index) {
                  final rule = _filteredRules![index];
                  return RuleWidget(
                    model: rule,
                    callback: linkCallback,
                    useRiftboundIcons: isCoreRulesFormattingEnabled,
                    shouldIndent: !_viewModel.isFiltered,
                    searchQuery: _highlightedRuleNumber == rule.number
                        ? _highlightedRuleSearchQuery
                        : _textController.text,
                    highlightSearchMatches: highlightSearchMatches,
                    animateHighlight: animationsEnabled,
                    highlightAnimationKey: _highlightedRuleNumber == rule.number
                        ? _highlightAnimationKey
                        : null,
                    onCardTap: (cardName) =>
                        cardLinkCallback(rule.number, cardName),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
