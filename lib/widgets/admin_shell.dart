import 'package:flutter/material.dart';

import '../core/routing/admin_destination.dart';
import '../main.dart';
import '../services/firebase_service.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  var _selectedIndex = 0;

  AdminDestination get _selected => AdminDestination.values[_selectedIndex];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 980;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            _DesktopNavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _AdminContent(
                title: _selected.label,
                child: _selected.screen,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_selected.label)),
      drawer: _MobileDrawer(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          Navigator.of(context).pop();
        },
      ),
      body: _selected.screen,
    );
  }
}

class _DesktopNavigationRail extends StatelessWidget {
  const _DesktopNavigationRail({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 248,
      child: NavigationRail(
        extended: true,
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        leading: const _BrandHeader(),
        trailing: const Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _SignOutButton(),
          ),
        ),
        destinations: [
          for (final destination in AdminDestination.values)
            NavigationRailDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.icon),
              label: Text(destination.label),
            ),
        ],
      ),
    );
  }
}

class _MobileDrawer extends StatelessWidget {
  const _MobileDrawer({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const _BrandHeader(),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: AdminDestination.values.length,
                itemBuilder: (context, index) {
                  final destination = AdminDestination.values[index];
                  return ListTile(
                    selected: selectedIndex == index,
                    leading: Icon(destination.icon),
                    title: Text(destination.label),
                    onTap: () => onDestinationSelected(index),
                  );
                },
              ),
            ),
            const _SignOutButton(),
          ],
        ),
      ),
    );
  }
}

class _AdminContent extends StatelessWidget {
  const _AdminContent({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 24, 32, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const _ThemeToggle(),
              const SizedBox(width: 12),
              const _AdminIdentity(),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;
        return Tooltip(
          message: isDark ? 'Switch to light mode' : 'Switch to dark mode',
          child: IconButton.filledTonal(
            onPressed: () {
              themeModeNotifier.value = isDark
                  ? ThemeMode.light
                  : ThemeMode.dark;
            },
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        );
      },
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_parking, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'SmartPark Admin',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminIdentity extends StatelessWidget {
  const _AdminIdentity();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseService.auth.currentUser;
    return Chip(
      avatar: const Icon(Icons.admin_panel_settings_outlined, size: 18),
      label: Text(user?.email ?? 'Admin'),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: OutlinedButton.icon(
        onPressed: FirebaseService.auth.signOut,
        icon: const Icon(Icons.logout),
        label: const Text('Sign out'),
      ),
    );
  }
}
