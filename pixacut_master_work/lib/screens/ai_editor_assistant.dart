import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import '../services/pixcut_api.dart';

class AiEditorAssistant extends StatefulWidget {
  const AiEditorAssistant({super.key, required this.onUseInEditor});
  final Future<void> Function(String text) onUseInEditor;
  @override State<AiEditorAssistant> createState() => _AiEditorAssistantState();
}
class _AiEditorAssistantState extends State<AiEditorAssistant> with SingleTickerProviderStateMixin {
  static const storage = FlutterSecureStorage();
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <_ChatMessage>[];
  late final AnimationController blink;
  bool busy = false;
  String mode = 'Chat';
  String provider = 'openai-compatible', endpoint = '', model = '', key = '';
  @override void initState() { super.initState(); blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 650)); _load(); }
  Future<void> _load() async { provider=(await storage.read(key:'pixcut_ai_provider')??'OpenAI-compatible').toLowerCase().contains('anthropic')?'anthropic':'openai-compatible'; endpoint=await storage.read(key:'pixcut_ai_base')??''; model=await storage.read(key:'pixcut_ai_model')??''; key=await storage.read(key:'pixcut_ai_key')??''; if(mounted)setState((){}); }
  String _instruction(String user) {
    final goal = switch(mode){'Image prompt'=>'Help with an image-generation request. Produce a precise image prompt that describes only what the user asked for. Do not add objects, text, style, setting, people, or details unless requested or clearly needed. If ambiguity materially changes the output, ask one concise question.', 'Video prompt'=>'Help with a video-generation request. Write a faithful video prompt with only requested subjects, action, setting, camera and timing details. Never add extra scenes, props, characters, transitions or story beats. Ask one concise clarification if needed.', _=>'Follow the user’s request exactly. Do not invent extra deliverables, additions or changes. Ask before expanding scope. Keep answers practical for editing.'};
    final prior = messages.length <= 1 ? '' : messages.take(messages.length - 1).map((m) => '${m.ai ? 'Assistant' : 'User'}: ${m.text}').join('\n');
    return 'You are PixaCut’s editing assistant. $goal\nConversation so far (use only as context; the newest request takes priority):\n$prior\nNewest user request: $user';
  }
  Future<void> send({String? text}) async { final request=(text??input.text).trim(); if(request.isEmpty||busy)return; if(key.isEmpty||endpoint.isEmpty||model.isEmpty){setState(()=>messages.addAll([_ChatMessage(request,false),_ChatMessage('Set and save your BYOK provider, model, endpoint, and key in Menu → AI providers first.',true)]));input.clear();return;} setState(()=>messages.add(_ChatMessage(request,false)));input.clear();busy=true;blink.repeat(reverse:true);setState((){});try{final response=await PixcutApi.aiRequest(provider:provider,endpoint:endpoint,model:model,apiKey:key,prompt:_instruction(request));if(mounted)setState(()=>messages.add(_ChatMessage(response,true)));}catch(e){if(mounted)setState(()=>messages.add(_ChatMessage('Request failed: $e',true)));}finally{busy=false;blink.stop();blink.value=0;if(mounted)setState((){});_scrollDown();}}
  void _scrollDown(){WidgetsBinding.instance.addPostFrameCallback((_){if(scroll.hasClients)scroll.animateTo(scroll.position.maxScrollExtent,duration:const Duration(milliseconds:220),curve:Curves.easeOut);});}
  Future<void> _editRequest(String text) async {input.text=text;input.selection=TextSelection.collapsed(offset:text.length);}
  @override void dispose(){input.dispose();scroll.dispose();blink.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PixaCut AI'), actions: [
        AnimatedBuilder(animation: blink, builder: (_, __) => Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Icon(Icons.auto_awesome, color: busy ? Color.lerp(Colors.white, Colors.cyan, blink.value) : Colors.white, size: 24),
        )),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(10), child: Wrap(spacing: 7, children: ['Chat','Image prompt','Video prompt'].map((m) => ChoiceChip(
          label: Text(m), selected: mode == m, onSelected: busy ? null : (_) => setState(() => mode = m),
        )).toList())),
        Expanded(child: messages.isEmpty ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.auto_awesome, size: 38), const SizedBox(height: 12),
            Text(mode == 'Chat' ? 'Ask for editing help, ideas, captions or instructions.' : mode == 'Image prompt' ? 'Describe the image you want. The assistant will refine a faithful prompt.' : 'Describe the video you want. The assistant will refine a faithful prompt.', textAlign: TextAlign.center),
            const SizedBox(height: 8), const Text('This BYOK assistant currently returns text and prompts. Direct image/video generation is not connected yet.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ))) : ListView.builder(controller: scroll, padding: const EdgeInsets.all(12), itemCount: messages.length, itemBuilder: (ctx, i) {
          final m = messages[i];
          return Align(alignment: m.ai ? Alignment.centerLeft : Alignment.centerRight, child: Container(
            margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12),
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(ctx).width * .88),
            decoration: BoxDecoration(color: m.ai ? Theme.of(ctx).colorScheme.surfaceContainerHighest : Theme.of(ctx).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(m.text), const SizedBox(height: 7), Wrap(spacing: 3, children: [
                IconButton(tooltip: 'Copy response/request', visualDensity: VisualDensity.compact, onPressed: () => Clipboard.setData(ClipboardData(text: m.text)), icon: const Icon(Icons.copy, size: 18)),
                IconButton(tooltip: 'Edit request', visualDensity: VisualDensity.compact, onPressed: () => _editRequest(m.text), icon: const Icon(Icons.edit, size: 18)),
                if (m.ai) IconButton(tooltip: 'Edit this text in PixaCut', visualDensity: VisualDensity.compact, onPressed: () => widget.onUseInEditor(m.text), icon: const Icon(Icons.edit_note, size: 20)),
              ]),
            ]),
          ));
        })),
        if (busy) const LinearProgressIndicator(),
        Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 12), child: Row(children: [
          Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5, enabled: !busy, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'Describe exactly what you need…', border: OutlineInputBorder()))),
          const SizedBox(width: 8), IconButton.filled(onPressed: busy ? null : () => send(), icon: const Icon(Icons.send)),
        ])),
      ]),
    );
  }

}
class _ChatMessage { const _ChatMessage(this.text,this.ai); final String text;final bool ai;}
