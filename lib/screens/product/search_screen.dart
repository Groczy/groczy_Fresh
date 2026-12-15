import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';
import '../../constants/responsive.dart';
import '../../providers/providers.dart';
import '../../widgets/product_grid.dart';
import '../../widgets/web_navbar.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String query;
  const SearchScreen({super.key, required this.query});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  Timer? _debounce;

  /// The query the grid is actually filtered by. Starts from the URL and is
  /// updated as the user types, so results change in real time.
  late String _query = widget.query.trim();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new search from the navbar (or "See all results") while this screen is
    // already open should update the field and the results.
    if (widget.query != oldWidget.query &&
        widget.query.trim() != _query &&
        widget.query != _controller.text) {
      _controller.text = widget.query;
      setState(() => _query = widget.query.trim());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    // Short debounce: keeps typing smooth without firing a query per keystroke.
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider(_query));
    final horizontal = Responsive.pagePadding(context).left;
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: const WebNavBar(showBack: true),
      backgroundColor: AppColors.background,
      body: Scrollbar(
        child: SingleChildScrollView(
          child: Responsive.centered(
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Text(
                    _query.isEmpty
                        ? 'Search products'
                        : 'Results for "$_query"',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontSize: isMobile ? 19 : 23,
                        ),
                  ),
                  const SizedBox(height: 14),
                  _LiveSearchField(
                    controller: _controller,
                    onChanged: _onChanged,
                    onSubmitted: (v) {
                      _debounce?.cancel();
                      setState(() => _query = v.trim());
                    },
                    onClear: () {
                      _debounce?.cancel();
                      _controller.clear();
                      setState(() => _query = '');
                    },
                  ),
                  const SizedBox(height: 12),
                  results.maybeWhen(
                    data: (list) => Text(
                      _query.isEmpty
                          ? 'Start typing to filter all products'
                          : '${list.length} ${list.length == 1 ? 'item' : 'items'} found',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                    orElse: () => const Row(
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Filtering products…',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  results.when(
                    data: (list) => list.isEmpty
                        ? _SearchEmpty(
                            query: _query,
                            message: _query.isEmpty
                                ? 'Type a product name to see matches'
                                : null,
                          )
                        : ProductGrid(products: list),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) => const _SearchEmpty(
                      message: 'Something went wrong while searching.',
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Search input on the results page — every keystroke narrows the grid.
class _LiveSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  const _LiveSearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      constraints: const BoxConstraints(maxWidth: 620),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(Icons.search_rounded,
              size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              autofocus: controller.text.isEmpty,
              textInputAction: TextInputAction.search,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(
                  fontSize: 14.5, color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search veggies, fruits, dairy…',
                hintStyle: TextStyle(
                    fontSize: 13.5, color: AppColors.textSecondary),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, __) {
              if (value.text.isEmpty) return const SizedBox(width: 8);
              return IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: AppColors.textSecondary),
                tooltip: 'Clear',
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SearchEmpty extends StatelessWidget {
  final String query;
  final String? message;
  const _SearchEmpty({this.query = '', this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded,
              size: 46, color: AppColors.textHint),
          const SizedBox(height: 14),
          Text(
            message ?? 'No products found for "$query"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try a different keyword or browse our categories.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.home),
            child: const Text('Back to home'),
          ),
        ],
      ),
    );
  }
}
