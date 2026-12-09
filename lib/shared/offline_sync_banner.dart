import 'package:flutter/material.dart';
import 'offline_sync_store.dart';

class OfflineSyncBanner extends StatelessWidget {
  const OfflineSyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<OfflineSyncState>(
      valueListenable: OfflineSyncStore.instance.state,
      builder: (context, syncState, _) {
        if (syncState.pendingCount == 0) return const SizedBox.shrink();
        final hasError = syncState.hasError;
        return Material(
          color: hasError ? const Color(0xFFFFE6E0) : const Color(0xFFFFF3D1),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    hasError ? Icons.sync_problem_rounded : Icons.sync_rounded,
                    color: hasError
                        ? const Color(0xFFB42318)
                        : const Color(0xFF8A5A00),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasError
                          ? 'هناك بيانات محفوظة على هذا الجهاز ولم تتم مزامنتها. تحقق من الاتصال أو صلاحية الحساب.${syncState.errorMessage == null ? '' : '\n${syncState.errorMessage}'}'
                          : 'تم حفظ البيانات على هذا الجهاز، وستتم مزامنتها عند عودة الاتصال.',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${syncState.pendingCount}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: OfflineSyncStore.instance.syncPending,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
