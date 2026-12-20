/// Leads feature: list, search, create/edit, offline sync, and role checks.
library;

export 'src/di/leads_module.dart';
export 'src/domain/entities/lead.dart';
export 'src/domain/repositories/lead_repository.dart';
export 'src/domain/usecases/create_lead_usecase.dart';
export 'src/domain/usecases/delete_lead_usecase.dart';
export 'src/domain/usecases/update_lead_usecase.dart';
export 'src/presentation/bloc/lead_list_bloc.dart';
export 'src/presentation/pages/lead_list_page.dart';
