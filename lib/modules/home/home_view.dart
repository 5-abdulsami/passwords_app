import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/unfocus_wrapper.dart';
import 'home_controller.dart';
import '../auth/settings_view.dart';
import 'add_password_view.dart';
import 'widgets/password_card.dart';
import 'widgets/folder_sidebar.dart';
import 'widgets/folder_chips_bar.dart';
import 'widgets/search_bar_widget.dart';

class HomeView extends StatelessWidget {
  HomeView({super.key});
  final HomeController controller = Get.put(HomeController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Get.to(() => SettingsView()),
          ),
        ],
      ),
      body: UnfocusWrapper(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWideScreen = constraints.maxWidth >= AppConstants.desktopBreakpoint;
            if (isWideScreen) {
              return _buildWideLayout(context, constraints);
            } else {
              return _buildMobileLayout(context);
            }
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => AddPasswordView(
          initialFolder: controller.selectedFolder.value,
        )),
        icon: const Icon(Icons.add),
        label: const Text('Add Password'),
      ),
    );
  }

  // Mobile Layout: Top Search & Folder Chips + List
  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      children: [
        const SearchBarWidget(),
        const FolderChipsBar(),
        Expanded(child: _buildPasswordList(context, crossAxisCount: 1)),
      ],
    );
  }

  // Desktop / Tablet Layout: Sidebar + Main Grid
  Widget _buildWideLayout(BuildContext context, BoxConstraints constraints) {
    final gridCount = constraints.maxWidth >= AppConstants.largeDesktopBreakpoint ? 3 : 2;

    return Row(
      children: [
        const FolderSidebar(),
        const VerticalDivider(width: 1, color: Colors.white10),
        // Main Content Area
        Expanded(
          child: Column(
            children: [
              const SearchBarWidget(),
              Expanded(child: _buildPasswordList(context, crossAxisCount: gridCount)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordList(BuildContext context, {required int crossAxisCount}) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final items = controller.filteredPasswords;

      if (items.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.folder_open, size: 64, color: Colors.grey[700]),
              const SizedBox(height: 16),
              Text(
                controller.searchQuery.value.isNotEmpty
                    ? 'No matching passwords found'
                    : 'No passwords in ${controller.selectedFolder.value}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Password'),
                onPressed: () => Get.to(() => AddPasswordView(
                  initialFolder: controller.selectedFolder.value,
                )),
              ),
            ],
          ),
        );
      }

      // Room below the last card so the Add Password button doesn't cover it.
      final listPadding = EdgeInsets.fromLTRB(
        16,
        16,
        16,
        96 + MediaQuery.paddingOf(context).bottom,
      );

      if (crossAxisCount == 1) {
        return ListView.builder(
          padding: listPadding,
          itemCount: items.length,
          itemBuilder: (context, index) {
            final password = items[index];
            return PasswordCard(
              password: password,
              onEdit: () => Get.to(() => AddPasswordView(password: password)),
              onDelete: () => controller.deletePassword(password.id!),
            );
          },
        );
      }

      return GridView.builder(
        padding: listPadding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: 1.7,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final password = items[index];
          return PasswordCard(
            password: password,
            onEdit: () => Get.to(() => AddPasswordView(password: password)),
            onDelete: () => controller.deletePassword(password.id!),
          );
        },
      );
    });
  }
}
