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

    final searchBar = CustomSearchBar(
      textController: _textController,
      onChanged: _viewModel.search,
      onSubmitted: _viewModel.search,
      onClear: clearSearch,
    );

    void linkCallback(
      String originatingRuleNumber,
      String destinationRuleNumber,
    ) {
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
                    searchQuery: _textController.text,
                    highlightSearchMatches: highlightSearchMatches,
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
