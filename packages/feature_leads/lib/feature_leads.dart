/// Leads feature: list, search, create/edit, offline sync, and role checks.
library;

export 'src/di/leads_module.dart';
export 'src/domain/entities/lead.dart';
export 'src/domain/lead_actor.dart';
export 'src/domain/repositories/lead_repository.dart';
export 'src/domain/usecases/create_lead_usecase.dart';
export 'src/domain/usecases/delete_lead_usecase.dart';
export 'src/domain/usecases/update_lead_usecase.dart';
export 'src/presentation/bloc/lead_detail_bloc.dart';
export 'src/presentation/bloc/lead_form_bloc.dart';
export 'src/presentation/bloc/lead_list_bloc.dart';
export 'src/presentation/pages/lead_detail_page.dart';
export 'src/presentation/pages/lead_form_page.dart';
export 'src/presentation/pages/lead_list_page.dart';
export 'src/presentation/widgets/offline_banner.dart';
