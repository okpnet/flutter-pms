import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:localized_values/localized_values.dart';
import 'package:pms_graphql/pms_graphql.dart'
    show AuditUserSource, SharedFileLink;
import 'package:report_model/report_model.dart';

/// レポートマスタ(`report`。画面ごとの標準 + 使えるレポート)の取得元(GraphQL 版。書き込みできる)。
///
/// 読み取りは DB のビュー `v_report_for_screen`。帳票の定義(JSON)のファイルは PocketBase にあり、DB は `trans_file`(名前・種類)
/// だけを持つ。保存の順は、共有ファイルの基準(担当者のアイコン)と同じ:
/// ① 名称(`names`)を共通関数(`shared_appellation_save`)で作る ② 選んだファイルを PocketBase へ上げる([IEntityFileTransfer.upload])
/// ③ その ID を `trans_file_id` にして、`trans_file` の行とレポートの行を **1 トランザクション**で登録する([SharedFileLink])。
/// ファイルを付け替えたときは、版(`revision`)を 1 つ上げる。
///
/// 標準(`is_default`)は、登録・更新では送らず、DB 関数 [setDefault](`report_set_default`)だけで切り替える。
/// 登録・更新・取り消しは管理者だけ(DB のトリガー `trg_00_admin_only_report`。エラーはそのまま画面の失敗の通知)。
/// コードの画面ごとの重複(`mstr_report_ix_code_active`)は、コードの項目の重複エラー。
///
/// パターン: Adapter(生成されたモデルと、画面の [EntityRecord] を変換する)
class ReportMasterRepository implements IEntityRepository {
  ReportMasterRepository(
    this.definition,
    this.client,
    this.fileTransfer, {
    this.auditUser,
  });

  @override
  final EntityDefinition definition;
  final GraphQLClient client;
  final IEntityFileTransfer fileTransfer;
  final AuditUserSource? auditUser;

  Future<String>? _languageId;

  static const _link = SharedFileLink(
    type: 'MstrReport',
    fields: {
      'names': 'UUID',
      'code': 'String',
      'infoAccessPathId': 'UUID',
      'isRecord': 'Boolean',
      'revision': 'Int',
      'remarks': 'String',
    },
  );

  Future<String> _language() => _languageId ??= _loadLanguage();

  Future<String> _loadLanguage() async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query { allSharedLanguageCodes(first: 20, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ??
        const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == 'ja') {
        return n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード ja が見つかりません');
  }

  Never _throwMapped(OperationException e) {
    final message = e.graphqlErrors.map((x) => x.message).join(' ');
    if (message.contains('名称には、いずれかの言語に値が必要')) {
      throw const EntityValidationException({
        'name': EntityFieldError.required,
      });
    }
    if (message.contains('mstr_report_ix_code_active')) {
      throw const EntityValidationException({
        'code': EntityFieldError.duplicate,
      });
    }
    throw e;
  }

  EntityRecord _record(
    Query$ReportForScreenPageRead$allVReportForScreens$nodes n,
  ) {
    final hasFile = n.hasFile == true && (n.transFileId ?? '').isNotEmpty;
    return EntityRecord(
      id: n.mstrReportId,
      values: {
        ...entityUpdaterValue(n),
        'accesspath': n.infoAccessPathId ?? '',
        'code': n.code ?? '',
        'name': LocalizedValues.fromDictionary(
          n.labels?.sharedDictionaryBySharedDictionaryNameId,
        ).resolve('ja'),
        'is_record': n.isRecord == true ? flagOn : '',
        'revision': '${n.revision ?? 1}',
        'is_default': n.isDefault == true ? 'はい' : 'いいえ',
        'file': hasFile
            ? EntityFile(
                id: n.transFileId!,
                name: n.fileName ?? '',
                mediaType: n.fileMediaType ?? '',
              ).toValue()
            : '',
        'remarks': n.remarks ?? '',
      },
    );
  }

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await client.query$ReportForScreenPageRead(
      Options$Query$ReportForScreenPageRead(
        variables: Variables$Query$ReportForScreenPageRead(
          first: first,
          offset: offset,
          languageCodeId: await _language(),
          filter: id == null
              ? null
              : Input$VReportForScreenFilter(
                  mstrReportId: Input$UUIDFilter(equalTo: id),
                ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVReportForScreens?.nodes ??
              const <
                Query$ReportForScreenPageRead$allVReportForScreens$nodes?
              >[])
        if (n != null) _record(n),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip);

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, id: id);
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  /// 名称を共通関数で作る・変える。返った呼称の ID を返す。
  Future<String> _saveName(
    String? appellationId,
    String name,
    String? staffId,
    String? historyId,
  ) async {
    final r = await client.mutate$ReportMasterAppellationSavePageCall(
      Options$Mutation$ReportMasterAppellationSavePageCall(
        variables: Variables$Mutation$ReportMasterAppellationSavePageCall(
          pAppellationId: appellationId,
          pName: {'ja': name},
          pStaffId: staffId,
          pStaffHistoryId: historyId,
        ),
      ),
    );
    final e = r.exception;
    if (e != null) _throwMapped(e);
    final id = r
        .parsedData
        ?.sharedAppellationSave
        ?.sharedAppellation
        ?.sharedAppellationsId;
    if (id == null) throw StateError('レポートの名称を保存できませんでした');
    return id;
  }

  /// 更新・取り消しに要る、いまの行の名称の ID(`names`)。
  Future<String?> _namesOf(String id) async {
    final r = await client.query$ReportMasterPageRfe(
      Options$Query$ReportMasterPageRfe(
        variables: Variables$Query$ReportMasterPageRfe(mstrReportId: id),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    return r.parsedData?.mstrReportByMstrReportId?.names;
  }

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    final name = record.valueOf('name').trim();
    final code = record.valueOf('code').trim();
    final path = record.valueOf('accesspath').trim();
    final remarks = record.valueOf('remarks').trim();
    final isRecord = record.valueOf('is_record') == flagOn;
    final file = EntityFile.tryParse(record.valueOf('file'));
    final errors = <String, EntityFieldError>{
      if (name.isEmpty) 'name': EntityFieldError.required,
      if (code.isEmpty) 'code': EntityFieldError.required,
      if (path.isEmpty) 'accesspath': EntityFieldError.required,
    };
    if (errors.isNotEmpty) throw EntityValidationException(errors);
    final au = await auditUser?.call();

    if (record.id.isEmpty) {
      final namesId = await _saveName(
        null,
        name,
        au?.staffId,
        au?.staffHistoryId,
      );
      String id;
      var fileValue = '';
      if (file == null) {
        final r = await client.mutate$ReportMasterPageCreate(
          Options$Mutation$ReportMasterPageCreate(
            variables: Variables$Mutation$ReportMasterPageCreate(
              names: namesId,
              code: code,
              infoAccessPathId: path,
              isRecord: isRecord,
              revision: 1,
              remarks: remarks.isEmpty ? null : remarks,
              updateUserId: au?.staffId,
              updateUserHistoryId: au?.staffHistoryId,
            ),
          ),
        );
        final e = r.exception;
        if (e != null) _throwMapped(e);
        final created =
            r.parsedData?.createMstrReport?.mstrReport?.mstrReportId;
        if (created == null) throw StateError('レポートを保存できませんでした');
        id = created;
      } else {
        final stored = await fileTransfer.ensureUploaded(file);
        try {
          id = await _link.attach(
            client,
            fileId: stored.id,
            name: stored.name,
            mediaType: stored.mediaType.isEmpty
                ? 'application/json'
                : stored.mediaType,
            values: {
              'names': namesId,
              'code': code,
              'infoAccessPathId': path,
              'isRecord': isRecord,
              'revision': 1,
              'remarks': remarks.isEmpty ? null : remarks,
            },
            staffId: au?.staffId,
            staffHistoryId: au?.staffHistoryId,
          );
        } on OperationException catch (e) {
          _throwMapped(e);
        }
        fileValue = stored.toValue();
      }
      return EntityRecord(
        id: id,
        values: {
          ...record.values,
          'revision': '1',
          'is_default': 'いいえ',
          'file': fileValue,
        },
      );
    }

    // 更新: 名称が変わったら共通関数で更新し、本体(コード・画面・備考)を更新する。ファイルが変わったら付け替えて版を上げる
    final current = await findById(record.id);
    final namesId = await _namesOf(record.id);
    if (current == null || namesId == null) {
      throw StateError('レポートが見つかりません');
    }
    if (name != current.valueOf('name')) {
      await _saveName(namesId, name, au?.staffId, au?.staffHistoryId);
    }
    final currentFileId = EntityFile.tryParse(current.valueOf('file'))?.id;
    final fileChanged = file != null && currentFileId != file.id;
    final revision =
        (int.tryParse(current.valueOf('revision')) ?? 1) +
        (fileChanged ? 1 : 0);
    final r = await client.mutate$ReportMasterPageEdit(
      Options$Mutation$ReportMasterPageEdit(
        variables: Variables$Mutation$ReportMasterPageEdit(
          mstrReportId: record.id,
          code: code,
          infoAccessPathId: path,
          isRecord: isRecord,
          revision: revision,
          remarks: remarks,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = r.exception;
    if (e != null) _throwMapped(e);
    var fileValue = record.valueOf('file');
    if (fileChanged) {
      final stored = await fileTransfer.ensureUploaded(file);
      await _link.replace(
        client,
        linkId: record.id,
        fileId: stored.id,
        name: stored.name,
        mediaType: stored.mediaType.isEmpty
            ? 'application/json'
            : stored.mediaType,
        staffId: au?.staffId,
        staffHistoryId: au?.staffHistoryId,
      );
      fileValue = stored.toValue();
    }
    return EntityRecord(
      id: record.id,
      values: {
        ...record.values,
        'revision': '$revision',
        'is_default': current.valueOf('is_default'),
        'file': fileValue,
      },
    );
  }

  @override
  Future<void> remove(String id) async {
    final au = await auditUser?.call();
    final r = await client.mutate$ReportMasterPageRemove(
      Options$Mutation$ReportMasterPageRemove(
        variables: Variables$Mutation$ReportMasterPageRemove(
          mstrReportId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }

  /// この画面の標準にする(DB 関数 `report_set_default`。同じ画面のいまの標準を外す。管理者だけ)。
  Future<void> setDefault(String id) async {
    final r = await client.mutate$ReportSetDefaultPageCall(
      Options$Mutation$ReportSetDefaultPageCall(
        variables: Variables$Mutation$ReportSetDefaultPageCall(pReportId: id),
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }
}
