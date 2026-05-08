// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
// import 'package:unity/features/geo_nearby/presentation/widgets/geo_map_view.dart';
// import 'package:unity/features/geo_nearby/presentation/widgets/nearby_peers_list.dart';
// import 'package:unity/shared_widgets/app_snackbar.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/theme/color/app_color.dart';

// class GeoNearbyScreen extends StatelessWidget {
//   const GeoNearbyScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: SharedAppBar(
//         titleText: 'Peers Nearby',
//         canShowBack: true,
//         actions: [
//           BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
//             builder: (context, state) {
//               final isVisible = state is GeoNearbySuccess ? state.isVisible : true;
//               return IconButton(
//                 icon: Icon(
//                   isVisible ? Icons.visibility : Icons.visibility_off,
//                   color: isVisible ? AppColor.primary : AppColor.textSecondary,
//                 ),
//                 onPressed: () {
//                   context.read<GeoNearbyBloc>().add(ToggleVisibilityEvent(!isVisible));
//                 },
//                 tooltip: 'Geo Visibility',
//               );
//             },
//           ),
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: () {
//               context.read<GeoNearbyBloc>().add(const FetchNearbyPeersEvent());
//             },
//             tooltip: 'Refresh',
//           ),
//         ],
//       ),
//       body: BlocListener<GeoNearbyBloc, GeoNearbyState>(
//         listener: (context, state) {
//           if (state is GeoNearbyError) {
//             AppSnackBar.showError(context, state.message);
//           }
//           if (state is GeoNearbySuccess && state.errorMessage != null) {
//             AppSnackBar.showError(context, state.errorMessage!);
//           }
//           if (state is GeoNearbyPermissionDenied) {
//              // Handle permission denied - maybe show a dialog or a button to open settings
//           }
//         },
//         child: Stack(
//           children: [
//             // Map fills the background
//             const Positioned.fill(
//               child: GeoMapView(),
//             ),
            
//             // Floating List Toggle or Overlay could go here if needed
            
//             // Draggable Bottom Sheet for the list
//             DraggableScrollableSheet(
//               initialChildSize: 0.4,
//               minChildSize: 0.15,
//               maxChildSize: 0.9,
//               builder: (context, scrollController) {
//                 return NearbyPeersList(scrollController: scrollController);
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
