import 'package:flutter_test/flutter_test.dart';
import 'package:pixcut/models/project.dart';
import 'package:pixcut/services/pro_feature_catalog.dart';
import 'package:pixcut/services/font_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixcut/services/creative_preview.dart';

void main() {
  test('catalogs contain 50 unique options split 25 free and 25 Pro', () {
    expect(ProFeatureCatalog.filters.length, 50);
    expect(ProFeatureCatalog.filters.toSet().length, 50);
    expect(ProFeatureCatalog.animations.length, 50);
    expect(ProFeatureCatalog.animations.toSet().length, 50);
    expect(ProFeatureCatalog.effects.length, 50);
    expect(ProFeatureCatalog.effects.toSet().length, 50);
    for (final category in ['Filters','Animations','Effects']) {
      final items=ProFeatureCatalog.listFor(category);
      expect(items.take(25).every((item)=>ProFeatureCatalog.isFree(category,item)),isTrue);
      expect(items.skip(25).every((item)=>!ProFeatureCatalog.isFree(category,item)),isTrue);
    }
    expect(PixcutFontCatalog.fonts.length, 50);
    expect(PixcutFontCatalog.fonts.toSet().length, 50);
  });


  test('all 50 filter labels have preview recipes', () {
    for (final label in ProFeatureCatalog.filters) {
      expect(sampleFilter(label), isNotNull, reason: 'Missing preview matrix for $label');
    }
  });

  test('free choices do not consume Pro trials; Pro trial is shared and capped at 20', () async {
    SharedPreferences.setMockInitialValues({});
    final usage=ProUsageStore();
    expect(await usage.consumeSuccessfulUse('filters',pro:true),true);
    expect(await usage.usage('filters'),0);
    expect(await usage.consumeSuccessfulUse('filters',pro:true),true);
    expect(await usage.usage('filters'),0);
    for(var i=0;i<20;i++) expect(await usage.consumeSuccessfulUse('filters',pro:false),true);
    expect(await usage.consumeSuccessfulUse('filters',pro:false),false);
    expect(await usage.usage('filters'),20);
    expect(await usage.consumeSuccessfulUse('effects',pro:false),true);
  });

  test('new projects have mutable independent collections', () {
    final t=DateTime.now();
    final one=PixcutProject(id:'1',title:'A',createdAt:t,updatedAt:t);
    final two=PixcutProject(id:'2',title:'B',createdAt:t,updatedAt:t);
    one.mediaPaths.add('asset-one');
    expect(two.mediaPaths,isEmpty);
  });

  test('project premium metadata survives JSON round trip', () {
    final now = DateTime.utc(2026, 1, 1);
    final project = PixcutProject(id: 'test-id', title: 'Test', createdAt: now, updatedAt: now,
      appliedProFeatures: ['Filters: Warm Cinema'], exportBlockedFeatures: ['Effects: Glow'], audioPaths: ['hive:audio/mp4:voice'], editOperations: [{'kind':'trim','data':{'start':0.1,'end':0.8}}], redoOperations: [{'kind':'text','data':{'text':'redo'}}]);
    final decoded = PixcutProject.decodeList(PixcutProject.encodeList([project])).single;
    expect(decoded.appliedProFeatures, ['Filters: Warm Cinema']);
    expect(decoded.exportBlockedFeatures, ['Effects: Glow']);
    expect(decoded.audioPaths, ['hive:audio/mp4:voice']);
    expect(decoded.editOperations.single['kind'], 'trim');
    expect(decoded.redoOperations.single['kind'], 'text');
  });
}
