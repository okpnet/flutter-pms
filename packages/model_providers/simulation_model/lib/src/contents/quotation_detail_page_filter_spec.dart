// quotation_detail_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/quotation_detail_page/quotation_detail_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(QuotationDetailPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class QuotationDetailPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransQuotationDetailFilter', {
    'transQuotationDetailId': FlatFilterPath([], 'transQuotationDetailId'),
    'transQuotationId': FlatFilterPath([], 'transQuotationId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'unitPrice': FlatFilterPath([], 'unitPrice'),
    'costBase': FlatFilterPath([], 'costBase'),
    'costMissing': FlatFilterPath([], 'costMissing'),
    'express': FlatFilterPath([], 'express'),
    'desiredDue': FlatFilterPath([], 'desiredDue'),
    'answerDue': FlatFilterPath([], 'answerDue'),
    'dueP50': FlatFilterPath([], 'dueP50'),
    'dueP90': FlatFilterPath([], 'dueP90'),
    'onTimeProbability': FlatFilterPath([], 'onTimeProbability'),
    'simRunId': FlatFilterPath([], 'simRunId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
