import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../domain/lead_actor.dart';
import '../bloc/lead_detail_bloc.dart';
import '../bloc/lead_form_bloc.dart';
import '../bloc/lead_list_bloc.dart';
import '../widgets/lead_list_status_view.dart';
import '../widgets/lead_list_tile.dart';
import '../widgets/lead_search_field.dart';
import 'lead_detail_page.dart';
import 'lead_form_page.dart';

class LeadListPage extends StatelessWidget {
  const LeadListPage({required this.actor, required this.onLogout, super.key});

  final LeadActor actor;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leads'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              context.read<LeadListBloc>().add(const LeadListRefreshed());
            },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New lead',
        onPressed: () => _openCreate(context),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          LeadSearchField(
            onChanged: (query) {
              context.read<LeadListBloc>().add(LeadListSearchChanged(query));
            },
          ),
          Expanded(
            child: BlocBuilder<LeadListBloc, LeadListState>(
              builder: (context, state) {
                return switch (state.status) {
                  LeadListStatus.initial || LeadListStatus.loading =>
                    const Center(child: CircularProgressIndicator()),
                  LeadListStatus.empty => LeadListStatusView(
                    icon: Icons.inbox_outlined,
                    title: state.query.isEmpty
                        ? 'No leads yet'
                        : 'No leads match your search',
                  ),
                  LeadListStatus.failure => LeadListStatusView(
                    icon: Icons.error_outline,
                    title: 'Unable to load leads',
                    message: state.message,
                    actionLabel: 'Retry',
                    onAction: () {
                      context.read<LeadListBloc>().add(const LeadListRetried());
                    },
                  ),
                  LeadListStatus.success => _LeadList(
                    state: state,
                    actor: actor,
                  ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreate(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) =>
              GetIt.instance<LeadFormBloc>(param1: actor)
                ..add(const LeadFormStarted()),
          child: LeadFormPage(actor: actor),
        ),
      ),
    );
  }
}

class _LeadList extends StatelessWidget {
  const _LeadList({required this.state, required this.actor});

  final LeadListState state;
  final LeadActor actor;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<LeadListBloc>();
        final refreshDone = bloc.stream.firstWhere(
          (state) => !state.isRefreshing,
        );
        bloc.add(const LeadListRefreshed());
        await refreshDone;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 240) {
            context.read<LeadListBloc>().add(const LeadListNextPageRequested());
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: state.leads.length + (state.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            if (index >= state.leads.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final lead = state.leads[index];
            return LeadListTile(
              lead: lead,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider(
                      create: (_) =>
                          GetIt.instance<LeadDetailBloc>(param1: lead.id)
                            ..add(const LeadDetailStarted()),
                      child: LeadDetailPage(actor: actor, leadId: lead.id),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
