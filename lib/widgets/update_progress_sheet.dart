// lib/widgets/update_progress_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_colors.dart';
import '../utils/image_utils.dart'; // ÚJ IMPORT

/// Közös bottom sheet az olvasási haladás frissítéséhez.
///
/// - Frissíti a `currentPage`-et és beállítja a `lastReadAt`-et.
/// - Ha az új oldalszám eléri a `totalPages`-t, `status: 'finished'`-re vált
///   és gratuláló dialógust mutat (cím + borító).
/// - Visszaad `true`-t, ha sikeres volt a mentés.
Future<bool> showUpdateProgressSheet({
  required BuildContext context,
  required String entryId,
  required int currentPage,
  required int totalPages,
  required String bookTitle,
  required String currentStatus,
  String? coverUrl,
}) async {
  double sliderValue = currentPage.toDouble();
  final pagesReadController = TextEditingController();

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (BuildContext sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext innerContext, StateSetter setModalState) {
          // Ha a könyv már be van fejezve, nem engedjük tovább állítani
          final isFinished = currentStatus == 'finished' || currentPage >= totalPages;

          // Élő előnézet számítása
          final String pagesPreview;
          final rawInput = pagesReadController.text.trim();
          final parsedInput = int.tryParse(rawInput);
          if (rawInput.isEmpty || parsedInput == null || parsedInput <= 0) {
            pagesPreview = '';
          } else {
            final newPage = (currentPage + parsedInput).clamp(0, totalPages);
            pagesPreview = 'You will reach page $newPage of $totalPages (today: +$parsedInput pages)';
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(innerContext).viewInsets.bottom,
              left: 24.0,
              right: 24.0,
              top: 24.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Update Reading Progress',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),

                if (isFinished) ...[
                  const Text(
                    'You have finished this book!',
                    style: TextStyle(
                      color: AppColors.forest,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ] else ...[
                  Text(
                    'Page ${sliderValue.toInt()} of $totalPages',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: AppColors.forest),
                  ),
                  const SizedBox(height: 16),
                  Slider(
                    value: sliderValue,
                    // EZ A LÉNYEG: a jelenlegi oldaltól indul, csak felfelé mehet
                    min: currentPage.toDouble(),
                    max: totalPages.toDouble(),
                    divisions: (totalPages - currentPage) > 0
                        ? (totalPages - currentPage)
                        : 1,
                    label: sliderValue.round().toString(),
                    activeColor: AppColors.forest,
                    onChanged: (double value) {
                      // Biztonsági háló: soha ne menjen a jelenlegi alá
                      if (value < currentPage) return;
                      setModalState(() {
                        sliderValue = value;
                        // A manuális csúszkálás törli az inputot,
                        // hogy ne legyen ellentmondás
                        pagesReadController.clear();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pagesReadController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    // Hogy a billentyűzet ne takarja el
                    scrollPadding: EdgeInsets.only(
                      bottom: MediaQuery.of(innerContext).viewInsets.bottom + 80,
                    ),
                    decoration: InputDecoration(
                      labelText: 'How many pages read today?',
                      hintText: 'Adds to current page',
                      helperText: pagesPreview,
                      helperStyle: const TextStyle(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w500,
                      ),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.menu_book),
                    ),
                    onChanged: (value) {
                      final pagesRead = int.tryParse(value);
                      if (pagesRead != null && pagesRead > 0) {
                        setModalState(() {
                          final newTotal = (currentPage + pagesRead).toDouble();
                          sliderValue = newTotal.clamp(
                            currentPage.toDouble(),
                            totalPages.toDouble(),
                          );
                        });
                      } else if (value.isEmpty) {
                        setModalState(() {
                          sliderValue = currentPage.toDouble();
                        });
                      } else {
                        // Csak frissítjük az előnézetet, hogy látszódjon
                        setModalState(() {});
                      }
                    },
                  ),
                ],

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isFinished
                        ? null
                        : () async {
                            final pageToSave = sliderValue.toInt();
                            final isFinishing = pageToSave >= totalPages &&
                                currentStatus != 'finished';

                            try {
                              final updateData = <String, dynamic>{
                                'currentPage': pageToSave,
                                'lastReadAt': FieldValue.serverTimestamp(),
                              };
                              if (isFinishing) {
                                updateData['status'] = 'finished';
                              }

                              await FirebaseFirestore.instance
                                  .collection('library_entries')
                                  .doc(entryId)
                                  .update(updateData);

                              if (innerContext.mounted) {
                                Navigator.of(innerContext).pop(true);
                              }

                              if (!context.mounted) return;

                              if (isFinishing) {
                                _showCongratulationsDialog(
                                  context,
                                  bookTitle,
                                  coverUrl,
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Progress saved successfully!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              debugPrint('Error saving progress: $e');
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to save: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forest,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isFinished ? 'Book finished' : 'Save Progress',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      );
    },
  );

  return result ?? false;
}

void _showCongratulationsDialog(
  BuildContext context,
  String bookTitle,
  String? coverUrl,
) {
  showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, color: Colors.amber, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Congratulations!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'You finished',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            // MÓDOSÍTVA: base64 borító
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 100,
                height: 150,
                child: ImageUtils.imageOrFallback(
                  base64: coverUrl,
                  fit: BoxFit.cover,
                  fallback: Container(
                    color: AppColors.sage,
                    child: const Icon(Icons.book, color: AppColors.forest),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              bookTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      );
    },
  );
}