// 生成物(tools/entity_gen/gen.js)。直接編集しない。
import 'package:entity_screens/entity_screens.dart';

/// 資源の実体の定義。キーは graphql_provider_lib のビュー(DB の列)に合わせる。
const List<EntityDefinition> resourceDefinitions = [
  EntityDefinition(
    key: 'capability',
    uniqueKeys: [
      ['code'],
    ],
    reverseLists: [ReverseList(entity: 'staffcapability', field: 'capability')],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(
        key: 'detail',
        kind: FieldKind.multiline,
        required: false,
      ),
      FieldDefinition(key: 'reference_value', kind: FieldKind.number),
      FieldDefinition(key: 'max', kind: FieldKind.number, required: false),
      FieldDefinition(key: 'min', kind: FieldKind.number, required: false),
      FieldDefinition(key: 'step', kind: FieldKind.number, required: false),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'license',
    uniqueKeys: [
      ['code'],
    ],
    reverseLists: [ReverseList(entity: 'stafflicense', field: 'license')],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(
        key: 'detail',
        kind: FieldKind.multiline,
        required: false,
      ),
      FieldDefinition(
        key: 'public_license',
        kind: FieldKind.choice,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(
        key: 'customer_license',
        kind: FieldKind.choice,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(
        key: 'organization_license',
        kind: FieldKind.choice,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'location',
    isTree: true,
    uniqueKeys: [
      ['code'],
    ],
    reverseLists: [ReverseList(entity: 'equipment', field: 'location')],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'control_code', required: false),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(key: 'department_name', required: false, readOnly: true),
      FieldDefinition(
        key: 'department_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(key: 'office_name', required: false, readOnly: true),
      FieldDefinition(
        key: 'use',
        kind: FieldKind.choice,
        options: ['使用中', '使用停止'],
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'equipmentcategory',
    uniqueKeys: [
      ['code'],
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(key: 'start', kind: FieldKind.date, required: false),
      FieldDefinition(key: 'end', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'equipment',
    uniqueKeys: [
      ['code'],
    ],
    reverseLists: [
      ReverseList(entity: 'inspectionoperation', field: 'equipment'),
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'control_code', required: false),
      FieldDefinition(key: 'label_code', required: false),
      FieldDefinition(
        key: 'item',
        kind: FieldKind.reference,
        reference: 'item',
        picker: true,
      ),
      FieldDefinition(key: 'item_name', required: false, readOnly: true),
      FieldDefinition(
        key: 'item_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(key: 'envelope', required: false, readOnly: true),
      FieldDefinition(
        key: 'category',
        kind: FieldKind.reference,
        reference: 'equipmentcategory',
      ),
      FieldDefinition(
        key: 'location',
        kind: FieldKind.reference,
        reference: 'location',
      ),
    ],
  ),
  EntityDefinition(
    key: 'inspectionkind',
    uniqueKeys: [
      ['code'],
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(
        key: 'cycle',
        kind: FieldKind.choice,
        options: ['日', '月', '年'],
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'inspectionitem',
    uniqueKeys: [
      ['code'],
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'pronunciation', required: false),
      FieldDefinition(
        key: 'kind',
        kind: FieldKind.reference,
        reference: 'inspectionkind',
      ),
    ],
  ),
  EntityDefinition(
    key: 'inspectionformula',
    owner: 'inspectionitem',
    fields: [FieldDefinition(key: 'expr', kind: FieldKind.condition)],
  ),
  EntityDefinition(
    key: 'inspectionoperation',
    uniqueKeys: [
      ['code'],
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(
        key: 'equipment',
        kind: FieldKind.reference,
        reference: 'equipment',
      ),
      FieldDefinition(key: 'equipment_name', required: false, readOnly: true),
      FieldDefinition(
        key: 'equipment_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_department_name',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_department_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'kind',
        kind: FieldKind.reference,
        reference: 'inspectionkind',
      ),
    ],
  ),
  EntityDefinition(
    key: 'operationline',
    owner: 'inspectionoperation',
    uniqueKeys: [
      ['item'],
    ],
    fields: [
      FieldDefinition(
        key: 'item',
        kind: FieldKind.reference,
        reference: 'inspectionitem',
      ),
      FieldDefinition(key: 'seq', kind: FieldKind.number),
      FieldDefinition(key: 'role', required: false),
    ],
  ),
  EntityDefinition(
    key: 'inspectionschedule',
    uniqueKeys: [
      ['code'],
    ],
    fields: [
      FieldDefinition(key: 'code'),
      FieldDefinition(key: 'name'),
      FieldDefinition(
        key: 'operation',
        kind: FieldKind.reference,
        reference: 'inspectionoperation',
      ),
      FieldDefinition(key: 'equipment_code', required: false, readOnly: true),
      FieldDefinition(key: 'equipment_name', required: false, readOnly: true),
      FieldDefinition(
        key: 'equipment_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_department_name',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_department_pronunciation',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_location_name',
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'equipment_location_pronunciation',
        required: false,
        readOnly: true,
      ),
    ],
  ),
  EntityDefinition(
    key: 'scheduledetail',
    owner: 'inspectionschedule',
    fields: [
      FieldDefinition(
        key: 'item',
        kind: FieldKind.reference,
        reference: 'inspectionitem',
      ),
      FieldDefinition(key: 'start', kind: FieldKind.date),
      FieldDefinition(key: 'end', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'staff',
        kind: FieldKind.reference,
        reference: 'staff',
      ),
    ],
  ),
  EntityDefinition(
    key: 'inspectionresult',
    owner: 'scheduledetail',
    fields: [
      FieldDefinition(key: 'date', kind: FieldKind.date),
      FieldDefinition(
        key: 'staff',
        kind: FieldKind.reference,
        reference: 'staff',
      ),
      FieldDefinition(
        key: 'result',
        kind: FieldKind.choice,
        options: ['合格', '不合格', '要再点検'],
      ),
      FieldDefinition(key: 'value', kind: FieldKind.multiline, required: false),
      FieldDefinition(key: 'note', kind: FieldKind.multiline, required: false),
    ],
  ),
  EntityDefinition(
    key: 'inspectionfile',
    owner: 'inspectionresult',
    fields: [
      FieldDefinition(key: 'file', kind: FieldKind.file),
      FieldDefinition(key: 'regdate', kind: FieldKind.date),
    ],
  ),
  EntityDefinition(
    key: 'equiptag',
    fields: [
      FieldDefinition(key: 'name'),
      FieldDefinition(key: 'file', kind: FieldKind.file),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'workcalendar',
    fields: [
      FieldDefinition(key: 'work_date', kind: FieldKind.date),
      FieldDefinition(
        key: 'equipment',
        kind: FieldKind.reference,
        required: false,
        reference: 'equipment',
      ),
      FieldDefinition(key: 'start_time'),
      FieldDefinition(key: 'work_interval'),
      FieldDefinition(key: 'holiday', kind: FieldKind.flag, required: false),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  // --- 手書きの実体(tools/entity_gen/gen.js は、この行より下を上書きしない) ---
  EntityDefinition(
    key: 'equipmentlent',
    viewOnly: true,
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'equipment',
        kind: FieldKind.reference,
        required: false,
        reference: 'equipment',
        readOnly: true,
      ),
      FieldDefinition(
        key: 'staff',
        kind: FieldKind.reference,
        required: false,
        reference: 'staff',
        readOnly: true,
      ),
      FieldDefinition(
        key: 'lent_at',
        kind: FieldKind.date,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'return_staff',
        kind: FieldKind.reference,
        required: false,
        reference: 'staff',
        readOnly: true,
      ),
      FieldDefinition(
        key: 'return_at',
        kind: FieldKind.date,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
        readOnly: true,
      ),
    ],
  ),
  EntityDefinition(
    key: 'inspectionreport',
    viewOnly: true,
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'inspect_record',
        kind: FieldKind.reference,
        required: false,
        reference: 'inspectionresult',
        readOnly: true,
      ),
      FieldDefinition(
        key: 'schedule_detail',
        kind: FieldKind.reference,
        required: false,
        reference: 'scheduledetail',
        readOnly: true,
      ),
      FieldDefinition(key: 'report_id', required: false, readOnly: true),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
        readOnly: true,
      ),
    ],
  ),
  EntityDefinition(
    key: 'equipmentprovision',
    viewOnly: true,
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'provision',
        required: false,
        readOnly: true,
        kind: FieldKind.reference,
        reference: 'provision',
      ),
      FieldDefinition(
        key: 'equipment',
        required: false,
        readOnly: true,
        kind: FieldKind.reference,
        reference: 'equipment',
      ),
      FieldDefinition(
        key: 'start_at',
        required: false,
        readOnly: true,
        kind: FieldKind.date,
      ),
      FieldDefinition(
        key: 'stop_at',
        required: false,
        readOnly: true,
        kind: FieldKind.date,
      ),
      FieldDefinition(
        key: 'remarks',
        required: false,
        readOnly: true,
        kind: FieldKind.multiline,
      ),
    ],
  ),
];
