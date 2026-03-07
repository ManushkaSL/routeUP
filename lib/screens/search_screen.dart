import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'leaderboard_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String? userAvatarUrl;

  const SearchScreen({super.key, this.isLoggedIn = false, this.userAvatarUrl});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with TickerProviderStateMixin {
  // Search field controllers
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  final TextEditingController _routeController = TextEditingController();

  // Focus nodes
  final FocusNode _fromFocus = FocusNode();
  final FocusNode _toFocus = FocusNode();
  final FocusNode _routeFocus = FocusNode();

  // Which field is active for suggestions
  _ActiveField? _activeField;

  List<String> _suggestions = [];
  int _selectedNavIndex = 0;

  // Form validation
  bool _fromError = false;
  bool _toError = false;

  late final List<AnimationController> _navControllers;
  late final AnimationController _searchAnimController;

  final List<_NavItem> _navItems = [
    _NavItem(label: 'Home', animation: 'assets/icons/Home.json'),
    _NavItem(label: 'Notifications', animation: 'assets/icons/Speaker.json'),
    _NavItem(label: 'Leaderboard', animation: 'assets/icons/Signal Icon.json'),
    _NavItem(
      label: 'Profile',
      animation: 'assets/icons/Face Scanner Icon.json',
    ),
  ];

  // Mock data
  final List<String> _locationData = [
    'Colombo Fort',
    'Kandy',
    'Galle',
    'Jaffna',
    'Negombo',
    'Matara',
    'Nugegoda',
    'Pettah',
    'Kurunegala',
    'Anuradhapura',
    'Dehiwala',
    'Maradana',
    'Moratuwa',
    'Ratnapura',
    'Badulla',
    'Trincomalee',
    'Batticaloa',
    'Vavuniya',
    'Polonnaruwa',
    'Hambantota',
  ];

  final List<String> _routeData = [
    '120',
    '187',
    '400',
    '15',
    '138',
    '99',
    '176',
    '2',
    '4',
    '6',
    '48',
    '57',
    '101',
    '155',
  ];

  @override
  void initState() {
    super.initState();

    _navControllers = List.generate(
      _navItems.length,
      (i) => AnimationController(vsync: this),
    );
    _searchAnimController = AnimationController(vsync: this);

    // From field listener
    _fromFocus.addListener(() {
      setState(() {
        if (_fromFocus.hasFocus) {
          _activeField = _ActiveField.from;
          _updateSuggestions(_fromController.text, isRoute: false);
        } else if (_activeField == _ActiveField.from) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    // To field listener
    _toFocus.addListener(() {
      setState(() {
        if (_toFocus.hasFocus) {
          _activeField = _ActiveField.to;
          _updateSuggestions(_toController.text, isRoute: false);
        } else if (_activeField == _ActiveField.to) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    // Route field listener
    _routeFocus.addListener(() {
      setState(() {
        if (_routeFocus.hasFocus) {
          _activeField = _ActiveField.route;
          _updateSuggestions(_routeController.text, isRoute: true);
        } else if (_activeField == _ActiveField.route) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    _fromController.addListener(() {
      if (_activeField == _ActiveField.from) {
        _updateSuggestions(_fromController.text, isRoute: false);
      }
      if (_fromError && _fromController.text.isNotEmpty) {
        setState(() => _fromError = false);
      }
    });

    _toController.addListener(() {
      if (_activeField == _ActiveField.to) {
        _updateSuggestions(_toController.text, isRoute: false);
      }
      if (_toError && _toController.text.isNotEmpty) {
        setState(() => _toError = false);
      }
    });

    _routeController.addListener(() {
      if (_activeField == _ActiveField.route) {
        _updateSuggestions(_routeController.text, isRoute: true);
      }
    });
  }

  void _updateSuggestions(String query, {required bool isRoute}) {
    final q = query.trim().toLowerCase();
    final source = isRoute ? _routeData : _locationData;
    setState(() {
      _suggestions = q.isEmpty
          ? source.take(6).toList()
          : source.where((s) => s.toLowerCase().contains(q)).toList();
    });
  }

  void _onSuggestionTap(String value) {
    switch (_activeField) {
      case _ActiveField.from:
        _fromController.text = value;
        _fromFocus.unfocus();
        break;
      case _ActiveField.to:
        _toController.text = value;
        _toFocus.unfocus();
        break;
      case _ActiveField.route:
        _routeController.text = value;
        _routeFocus.unfocus();
        break;
      case null:
        break;
    }
    setState(() {
      _activeField = null;
      _suggestions = [];
    });
  }

  void _swapLocations() {
    final temp = _fromController.text;
    _fromController.text = _toController.text;
    _toController.text = temp;
  }

  bool _validateAndSearch() {
    setState(() {
      _fromError = _fromController.text.trim().isEmpty;
      _toError = _toController.text.trim().isEmpty;
    });
    return !_fromError && !_toError;
  }

  @override
  void dispose() {
    for (final c in _navControllers) c.dispose();
    _searchAnimController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _routeController.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    _routeFocus.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    setState(() => _selectedNavIndex = index);
    final controller = _navControllers[index];
    controller.reset();
    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: Size.zero,
        child: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      ),
      body: _buildBody(),
      bottomNavigationBar: Builder(
        builder: (context) {
          final sw = MediaQuery.of(context).size.width;
          final sh = MediaQuery.of(context).size.height;
          return Padding(
            padding: EdgeInsets.fromLTRB(sw * 0.05, 0, sw * 0.05, sh * 0.032),
            child: Container(
              height: sh * 0.088,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(sw * 0.07),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E5FAD).withOpacity(0.12),
                    blurRadius: 24,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(sw * 0.07),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_navItems.length, (index) {
                    final item = _navItems[index];
                    final isSelected = _selectedNavIndex == index;
                    return GestureDetector(
                      onTap: () => _onNavTap(index),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.035,
                          vertical: sh * 0.01,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1E5FAD).withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(sw * 0.045),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: sw * 0.07,
                              height: sw * 0.07,
                              child: Lottie.asset(
                                item.animation,
                                controller: _navControllers[index],
                                onLoaded: (composition) {
                                  _navControllers[index].duration =
                                      composition.duration;
                                },
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  _fallbackIcon(index),
                                  color: isSelected
                                      ? const Color(0xFF1E5FAD)
                                      : const Color(0xFFADB5C8),
                                  size: sw * 0.055,
                                ),
                              ),
                            ),
                            SizedBox(height: sh * 0.004),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isSelected
                                    ? const Color(0xFF1E5FAD)
                                    : const Color(0xFFADB5C8),
                              ),
                              child: Text(item.label),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedNavIndex) {
      case 1:
        return const NotificationsScreen();
      case 2:
        return const LeaderboardScreen();
      case 3:
        return const ProfileScreen();
      case 0:
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width; // screen width
    final sh = mq.size.height; // screen height
    final st = mq.padding.top; // status bar height

    // ── Responsive sizing tokens ──
    final hPad = sw * 0.05; // 5% horizontal padding for floating cards
    final appBarTop = st + sh * 0.012; // small gap below status bar
    final appBarH = sh * 0.072; // ~7.2% of screen height
    final gapBetween = sh * 0.018; // gap between AppBar and search card
    final searchTop = appBarTop + appBarH + gapBetween;
    final contentTopPad =
        searchTop + sh * 0.32; // below search card (~32% card height)
    final navBottomPad = sh * 0.13; // clear the floating nav bar

    return Stack(
      children: [
        // ── Main scrollable content (empty state or suggestions) ──
        Positioned.fill(
          child: (_suggestions.isNotEmpty && _activeField != null)
              ? ListView.separated(
                  padding: EdgeInsets.only(
                    left: hPad,
                    right: hPad,
                    top: contentTopPad,
                    bottom: navBottomPad,
                  ),
                  itemCount: _suggestions.length,
                  separatorBuilder: (_, __) => SizedBox(height: sh * 0.01),
                  itemBuilder: (context, i) {
                    final s = _suggestions[i];
                    final isRoute = _activeField == _ActiveField.route;
                    return GestureDetector(
                      onTap: () => _onSuggestionTap(s),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.035,
                          vertical: sh * 0.016,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(sw * 0.035),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: sw * 0.09,
                              height: sw * 0.09,
                              decoration: BoxDecoration(
                                color: isRoute
                                    ? const Color(0xFFFFF3E0)
                                    : const Color(0xFFEBF2FF),
                                borderRadius: BorderRadius.circular(sw * 0.025),
                              ),
                              child: Icon(
                                isRoute
                                    ? Icons.directions_bus_rounded
                                    : Icons.location_on_rounded,
                                color: isRoute
                                    ? const Color(0xFFE65100)
                                    : const Color(0xFF1E5FAD),
                                size: sw * 0.045,
                              ),
                            ),
                            SizedBox(width: sw * 0.03),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isRoute ? 'Route $s' : s,
                                    style: TextStyle(
                                      fontSize: sw * 0.037,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF1A1A2E),
                                    ),
                                  ),
                                  if (!isRoute)
                                    Text(
                                      'Sri Lanka',
                                      style: TextStyle(
                                        fontSize: sw * 0.029,
                                        color: const Color(0xFFADB5C8),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.north_west_rounded,
                              size: sw * 0.038,
                              color: const Color(0xFFCCD3E0),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: contentTopPad,
                    bottom: navBottomPad,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Lottie.asset(
                          'assets/animations/Bus Transport.json',
                          width: sw * 0.45,
                          height: sw * 0.45,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.directions_bus_rounded,
                            color: const Color(0xFF1E5FAD),
                            size: sw * 0.18,
                          ),
                        ),
                        SizedBox(height: sh * 0.02),
                        Text(
                          'Plan your journey',
                          style: TextStyle(
                            fontSize: sw * 0.042,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A3C6E),
                          ),
                        ),
                        SizedBox(height: sh * 0.008),
                        Text(
                          'Enter your start and destination\nto find the best routes',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: sw * 0.034,
                            color: const Color(0xFF8E9BB5),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),

        // ── Floating AppBar ──
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, sh * 0.012, hPad, 0),
              child: Container(
                height: appBarH,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(sw * 0.055),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E5FAD).withOpacity(0.12),
                      blurRadius: 24,
                      spreadRadius: 0,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: EdgeInsets.symmetric(horizontal: sw * 0.04),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/routeUP_logo.png',
                      width: sw * 0.07,
                      height: sw * 0.07,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.directions_bus_rounded,
                        color: const Color(0xFF1E5FAD),
                        size: sw * 0.065,
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      'RouteUP',
                      style: TextStyle(
                        color: const Color(0xFF1A3C6E),
                        fontSize: sw * 0.048,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {},
                      child: widget.isLoggedIn
                          ? CircleAvatar(
                              radius: sw * 0.043,
                              backgroundColor: const Color(0xFF1E5FAD),
                              backgroundImage: widget.userAvatarUrl != null
                                  ? NetworkImage(widget.userAvatarUrl!)
                                  : null,
                              child: widget.userAvatarUrl == null
                                  ? Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: sw * 0.045,
                                    )
                                  : null,
                            )
                          : CircleAvatar(
                              radius: sw * 0.043,
                              backgroundColor: const Color(0xFFEBF2FF),
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: const Color(0xFF1E5FAD),
                                size: sw * 0.05,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Floating Search Card (sits below AppBar with % gap) ──
        Positioned(
          left: hPad,
          right: hPad,
          top: searchTop,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(sw * 0.06),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E5FAD).withOpacity(0.13),
                  blurRadius: 28,
                  spreadRadius: 0,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.07),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: EdgeInsets.all(sw * 0.04),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // From & To fields with swap button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        top: sh * 0.016,
                        right: sw * 0.025,
                      ),
                      child: _buildConnectorLine(),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          _buildLocationField(
                            controller: _fromController,
                            focusNode: _fromFocus,
                            hintText: 'From? (start location)',
                            hasError: _fromError,
                            errorText: 'Start location is required',
                            isRequired: true,
                          ),
                          SizedBox(height: sh * 0.01),
                          _buildLocationField(
                            controller: _toController,
                            focusNode: _toFocus,
                            hintText: 'To? (destination)',
                            hasError: _toError,
                            errorText: 'Destination is required',
                            isRequired: true,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: sh * 0.01, left: sw * 0.02),
                      child: _buildSwapButton(),
                    ),
                  ],
                ),

                SizedBox(height: sh * 0.014),

                // Divider with "Optional" label
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        color: const Color(0xFFEBEFF8),
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      'Route No. (optional)',
                      style: TextStyle(
                        fontSize: sw * 0.028,
                        color: const Color(0xFFADB5C8),
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: const Color(0xFFEBEFF8),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: sh * 0.014),

                // Route number + Search button
                Row(
                  children: [
                    Expanded(child: _buildRouteField()),
                    SizedBox(width: sw * 0.025),
                    _buildSearchButton(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Vertical connector line with origin dot, line, and destination dot
  Widget _buildConnectorLine() {
    return SizedBox(
      width: 16,
      height: 94,
      child: CustomPaint(painter: _ConnectorPainter()),
    );
  }

  Widget _buildSwapButton() {
    return GestureDetector(
      onTap: _swapLocations,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFEBF2FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.swap_vert_rounded,
          color: Color(0xFF1E5FAD),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildLocationField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required bool hasError,
    required String errorText,
    required bool isRequired,
  }) {
    final isFocused = focusNode.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F6FB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError
                  ? const Color(0xFFE53935)
                  : isFocused
                  ? const Color(0xFF1E5FAD)
                  : const Color(0xFFDDE3EF),
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1A1A2E),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(
                color: Color(0xFFADB5C8),
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: Color(0xFFADB5C8),
                        size: 16,
                      ),
                      onPressed: () {
                        controller.clear();
                        focusNode.requestFocus();
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 3),
            child: Text(
              errorText,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFE53935),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRouteField() {
    final isFocused = _routeFocus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFocused ? const Color(0xFF1E5FAD) : const Color(0xFFDDE3EF),
          width: 1.5,
        ),
      ),
      child: TextField(
        controller: _routeController,
        focusNode: _routeFocus,
        keyboardType: TextInputType.number,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1A1A2E),
        ),
        decoration: InputDecoration(
          hintText: 'Route number (e.g. 120)',
          hintStyle: const TextStyle(
            color: Color(0xFFADB5C8),
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.tag_rounded,
            color: Color(0xFFADB5C8),
            size: 18,
          ),
          suffixIcon: _routeController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: Color(0xFFADB5C8),
                    size: 16,
                  ),
                  onPressed: () {
                    _routeController.clear();
                    _routeFocus.requestFocus();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        _searchAnimController.reset();
        _searchAnimController.forward();
        if (_validateAndSearch()) {
          // TODO: trigger actual search
        }
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: SizedBox(
            width: 42,
            height: 42,
            child: Lottie.asset(
              'assets/icons/Research Icon.json',
              controller: _searchAnimController,
              onLoaded: (composition) {
                _searchAnimController.duration = composition.duration;
              },
              fit: BoxFit.contain,
              delegates: LottieDelegates(
                values: [
                  ValueDelegate.colorFilter(
                    ['**'],
                    value: const ColorFilter.mode(
                      Color(0xFF1E5FAD),
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
              errorBuilder: (_, __, ___) => const Icon(
                Icons.search_rounded,
                color: Color(0xFF1E5FAD),
                size: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _fallbackIcon(int index) {
    switch (index) {
      case 0:
        return Icons.home_rounded;
      case 1:
        return Icons.notifications_rounded;
      case 2:
        return Icons.leaderboard_rounded;
      case 3:
        return Icons.person_rounded;
      default:
        return Icons.circle;
    }
  }
}

// Enum for active field tracking
enum _ActiveField { from, to, route }

// Custom painter for the from→to connector line
class _ConnectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double dotRadius = 5.0;
    const Color lineColor = Color(0xFFCBD5E8);
    const Color originColor = Color(0xFF1E5FAD);
    const Color destinationColor = Color(0xFF2ECC71);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Dashed line between dots
    final double startY = dotRadius * 2 + 4;
    final double endY = size.height - dotRadius * 2 - 4;
    double y = startY + 4;
    const double dashLength = 4;
    const double dashGap = 4;
    while (y < endY) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + dashLength).clamp(0, endY)),
        linePaint,
      );
      y += dashLength + dashGap;
    }

    // Origin dot (filled blue)
    final originPaint = Paint()
      ..color = originColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width / 2, dotRadius + 2),
      dotRadius,
      originPaint,
    );

    // Destination dot (filled green)
    final destPaint = Paint()
      ..color = destinationColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width / 2, size.height - dotRadius - 2),
      dotRadius,
      destPaint,
    );

    // White rings around dots
    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(
      Offset(size.width / 2, dotRadius + 2),
      dotRadius,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height - dotRadius - 2),
      dotRadius,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavItem {
  final String label;
  final String animation;

  const _NavItem({required this.label, required this.animation});
}
