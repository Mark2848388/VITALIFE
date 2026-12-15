import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  }
  runApp(const VitaLifeApp());
}

bool get cloudReady => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
SupabaseClient? get db => cloudReady ? Supabase.instance.client : null;

class VitaLifeApp extends StatefulWidget {
  const VitaLifeApp({super.key});
  @override
  State<VitaLifeApp> createState() => _VitaLifeAppState();
}

class _VitaLifeAppState extends State<VitaLifeApp> {
  ThemeMode mode = ThemeMode.system;
  void toggleTheme() => setState(() => mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'VITALIFE', debugShowCheckedModeBanner: false, themeMode: mode,
    theme: _theme(Brightness.light), darkTheme: _theme(Brightness.dark),
    home: cloudReady ? AuthGate(onTheme: toggleTheme) : DemoHome(onTheme: toggleTheme),
  );

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF5367E8), brightness: brightness);
    return ThemeData(useMaterial3: true, fontFamily: 'Roboto', brightness: brightness, colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xFF101116) : const Color(0xFFF6F7FA),
      cardTheme: CardThemeData(color: dark ? const Color(0xFF1B1D25) : Colors.white, elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: dark ? Colors.white10 : const Color(0xFFE9EAF0)))),
      appBarTheme: AppBarTheme(centerTitle: false, scrolledUnderElevation: 0, backgroundColor: dark ? const Color(0xFF101116) : const Color(0xFFF6F7FA)),
      inputDecorationTheme: InputDecorationTheme(filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: db!.auth.onAuthStateChange,
    builder: (context, snapshot) => db!.auth.currentUser == null
      ? LoginPage(onTheme: onTheme) : MainShell(onTheme: onTheme),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(); final password = TextEditingController();
  bool busy = false; bool signup = false;
  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6) { _message('Укажи email и пароль минимум из 6 символов'); return; }
    setState(() => busy = true);
    try {
      if (signup) {
        await db!.auth.signUp(email: email.text.trim(), password: password.text);
        _message('Аккаунт создан. Если включено подтверждение email, проверь почту.');
      } else {
        await db!.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) { _message(e.message); }
    catch (_) { _message('Не удалось выполнить вход. Проверь подключение.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  void _message(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 430), child: Padding(
    padding: const EdgeInsets.all(28), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const BrandMark(), const SizedBox(height: 32), Text(signup ? 'Создать аккаунт' : 'С возвращением', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8), Text('Твой прогресс в учёбе, спорте и повседневной жизни.', style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 28), TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline))),
      const SizedBox(height: 12), TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Пароль', prefixIcon: Icon(Icons.lock_outline))),
      const SizedBox(height: 18), SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Подождите…' : signup ? 'Зарегистрироваться' : 'Войти'))),
      TextButton(onPressed: () => setState(() => signup = !signup), child: Text(signup ? 'Уже есть аккаунт? Войти' : 'Нет аккаунта? Зарегистрироваться')),
      Align(alignment: Alignment.centerRight, child: IconButton(onPressed: widget.onTheme, icon: const Icon(Icons.brightness_6_outlined))),
    ]),
  ))));
}

class DemoHome extends StatelessWidget {
  const DemoHome({super.key, required this.onTheme});
  final VoidCallback onTheme;
  @override
  Widget build(BuildContext context) => MainShell(onTheme: onTheme, demo: true);
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.onTheme, this.demo = false});
  final VoidCallback onTheme; final bool demo;
  @override
  State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  int tab = 0;
  final Map<String, List<Map<String, dynamic>>> demoEntries = {
    'habit': [{'title':'Утренняя зарядка','detail':'Каждый день','done':true},{'title':'Читать 20 минут','detail':'Развитие','done':false}],
    'study': [{'type':'task','title':'Повторить 15 английских слов','detail':'Английский · сегодня','done':false},{'type':'task','title':'Решить задачи по алгебре','detail':'Математика · 5 упражнений','done':true},{'type':'subject','title':'Английский язык','detail':'Лексика, грамматика и аудирование','done':false},{'type':'subject','title':'Математика','detail':'Алгебра и геометрия','done':false},{'type':'note','title':'Неправильные глаголы','detail':'go — went — gone; see — saw — seen','done':false},{'type':'flashcard','title':'What does “although” mean?','detail':'Хотя, несмотря на то что','done':false}],
    'workout': [{'title':'Бег','detail':'3,2 км · 22 мин','done':true},{'title':'Силовая тренировка','detail':'Верх тела · 35 мин','done':false}],
    'meal': [{'title':'Овсянка с бананом','detail':'350 ккал · Б 12 · Ж 8 · У 58','done':true},{'title':'Обед','detail':'Добавь приём пищи','done':false}],
  };
  final titles = ['Обзор','Привычки','Учёба','Спорт','Питание','Прогресс'];
  @override
  Widget build(BuildContext context) {
    final pages = [OverviewPage(onOpen: (i) => setState(() => tab = i), demo: widget.demo, entries: demoEntries),
      ModulePage(kind:'habit', title:'Привычки', subtitle:'Маленькие действия — большие изменения', icon:Icons.check_circle_outline, demo:widget.demo, demoEntries:demoEntries),
      StudyPage(demo:widget.demo, demoEntries:demoEntries),
      ModulePage(kind:'workout', title:'Спорт', subtitle:'Тренировки для разных видов спорта', icon:Icons.fitness_center, demo:widget.demo, demoEntries:demoEntries),
      ModulePage(kind:'meal', title:'Питание', subtitle:'Дневник питания и дневные КБЖУ', icon:Icons.restaurant_outlined, demo:widget.demo, demoEntries:demoEntries),
      ProgressPage(demo:widget.demo, demoEntries:demoEntries)];
    return Scaffold(appBar: AppBar(title: const BrandMark(), actions:[IconButton(tooltip:'ИИ-помощник',onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AiPage(demo:widget.demo))),icon:const Icon(Icons.auto_awesome_outlined)),IconButton(tooltip:'Тема',onPressed:widget.onTheme,icon:const Icon(Icons.contrast))]),
      body: Column(children:[if(widget.demo) MaterialBanner(content:const Text('Демо-режим: подключи Supabase, чтобы включить аккаунты и синхронизацию.'),leading:const Icon(Icons.cloud_off_outlined),actions:[TextButton(onPressed:()=>showDialog(context:context,builder:(_)=>const SetupDialog()),child:const Text('Как подключить'))]),Expanded(child:pages[tab])]),
      bottomNavigationBar: NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view_outlined),selectedIcon:Icon(Icons.grid_view),label:'Обзор'),NavigationDestination(icon:Icon(Icons.check_circle_outline),label:'Привычки'),NavigationDestination(icon:Icon(Icons.menu_book_outlined),label:'Учёба'),NavigationDestination(icon:Icon(Icons.fitness_center),label:'Спорт'),NavigationDestination(icon:Icon(Icons.restaurant_outlined),label:'Питание'),NavigationDestination(icon:Icon(Icons.insights_outlined),label:'Прогресс')]),
    );
  }
}

class BrandMark extends StatelessWidget { const BrandMark({super.key}); @override Widget build(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[Container(width:30,height:30,decoration:BoxDecoration(color:Theme.of(context).colorScheme.primary,borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.bolt,color:Colors.white,size:20)),const SizedBox(width:9),const Text('VITALIFE',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1.3))]); }

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key,required this.onOpen,required this.demo,required this.entries});
  final ValueChanged<int> onOpen; final bool demo; final Map<String,List<Map<String,dynamic>>> entries;
  @override
  Widget build(BuildContext context) => ListView(padding:const EdgeInsets.fromLTRB(18,10,18,28),children:[
    Text(DateFormat('EEEE, d MMMM', 'ru').format(DateTime.now()),style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:Theme.of(context).colorScheme.secondary)),
    const SizedBox(height:8),Text('Твой день.\nТвой прогресс.',style:Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight:FontWeight.w800,height:1.05)),
    const SizedBox(height:18),Card(child:Padding(padding:const EdgeInsets.all(18),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Сегодня в фокусе',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:7),const Text('Двигайся в своём темпе и отмечай важные шаги.'),const SizedBox(height:12),FilledButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AiPage(demo:demo))),icon:const Icon(Icons.auto_awesome,size:17),label:const Text('Спросить ИИ'))])),const SizedBox(width:12),CircleAvatar(radius:34,backgroundColor:Theme.of(context).colorScheme.primaryContainer,child:Icon(Icons.bolt,size:34,color:Theme.of(context).colorScheme.primary))]))),
    const SizedBox(height:20),Text('Твои направления',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:10),
    _FeatureTile(icon:Icons.check_circle_outline,title:'Привычки',subtitle:'Ежедневные действия',onTap:()=>onOpen(1)),_FeatureTile(icon:Icons.menu_book_outlined,title:'Учёба',subtitle:'Расписание и задания',onTap:()=>onOpen(2)),_FeatureTile(icon:Icons.fitness_center,title:'Спорт',subtitle:'Планы и тренировки',onTap:()=>onOpen(3)),_FeatureTile(icon:Icons.restaurant_outlined,title:'Питание и КБЖУ',subtitle:'Калории, белки, жиры, углеводы',onTap:()=>onOpen(4)),_FeatureTile(icon:Icons.insights_outlined,title:'Мой прогресс',subtitle:'Сводная статистика и достижения',onTap:()=>onOpen(5)),
    const SizedBox(height:14),Text('Быстрый старт',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:8),Text('Добавь привычку, запиши тренировку или внеси первый приём пищи. История будет собираться в одном месте.',style:Theme.of(context).textTheme.bodyMedium),
  ]);
}
class _FeatureTile extends StatelessWidget {const _FeatureTile({required this.icon,required this.title,required this.subtitle,required this.onTap});final IconData icon;final String title,subtitle;final VoidCallback onTap;@override Widget build(BuildContext context)=>Card(child:ListTile(onTap:onTap,leading:CircleAvatar(backgroundColor:Theme.of(context).colorScheme.secondaryContainer,child:Icon(icon,color:Theme.of(context).colorScheme.onSecondaryContainer)),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(subtitle),trailing:const Icon(Icons.chevron_right)));}

class ModulePage extends StatefulWidget {
  const ModulePage({super.key,required this.kind,required this.title,required this.subtitle,required this.icon,required this.demo,required this.demoEntries});
  final String kind,title,subtitle;final IconData icon;final bool demo;final Map<String,List<Map<String,dynamic>>> demoEntries;
  @override State<ModulePage> createState()=>_ModulePageState();
}
class _ModulePageState extends State<ModulePage> {
  List<Map<String,dynamic>> rows=[];bool loading=true;StreamSubscription? subscription;
  @override void initState(){super.initState();_load();if(!widget.demo){subscription=db!.from('entries').stream(primaryKey:['id']).eq('kind',widget.kind).listen((data){if(mounted)setState(()=>rows=data);});}}
  Future<void> _load() async {if(widget.demo){rows=List<Map<String,dynamic>>.from(widget.demoEntries[widget.kind]??[]);}else{try{rows=await db!.from('entries').select().eq('kind',widget.kind).order('created_at',ascending:false);}catch(_){rows=[];}}if(mounted)setState(()=>loading=false);}
  Future<void> _add() async {final title=TextEditingController();final detail=TextEditingController();final calories=TextEditingController();final protein=TextEditingController();final fat=TextEditingController();final carbs=TextEditingController();final isMeal=widget.kind=='meal';final isWorkout=widget.kind=='workout';final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text('Добавить: ${widget.title.toLowerCase()}'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:title,decoration:const InputDecoration(labelText:'Название')),const SizedBox(height:8),TextField(controller:detail,decoration:InputDecoration(labelText:isMeal?'Калории и КБЖУ':isWorkout?'Вид спорта, длительность, дистанция':'Описание')),if(isMeal)...[const SizedBox(height:8),TextField(controller:calories,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Калории (ккал)')),const SizedBox(height:8),Row(children:[Expanded(child:TextField(controller:protein,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Белки, г'))),const SizedBox(width:8),Expanded(child:TextField(controller:fat,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Жиры, г'))),const SizedBox(width:8),Expanded(child:TextField(controller:carbs,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Углеводы, г')))])]])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Сохранить'))]));
    if(ok!=true||title.text.trim().isEmpty)return;double number(TextEditingController c)=>double.tryParse(c.text.trim().replaceAll(',','.'))??0;final payload={'title':title.text.trim(),'detail':detail.text.trim(),'calories':number(calories),'protein':number(protein),'fat':number(fat),'carbs':number(carbs),'done':false,'created_at':DateTime.now().toIso8601String()};
    if(widget.demo){setState(()=>rows.insert(0,payload));widget.demoEntries[widget.kind]=rows;}else{try{await db!.from('entries').insert({'user_id':db!.auth.currentUser!.id,'kind':widget.kind,'payload':payload});}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Не удалось сохранить: $e')));}}
  }
  Future<void> _toggle(int index) async {final row=rows[index];if(widget.demo){setState(()=>row['done']=!(row['done']==true));}else{final id=row['id'];await db!.from('entries').update({'payload':{...(row['payload'] as Map<String,dynamic>),'done':!((row['payload'] as Map)['done']==true)}}).eq('id',id);}}
  @override void dispose(){subscription?.cancel();super.dispose();}
  @override Widget build(BuildContext context){final isMeal=widget.kind=='meal';return ListView(padding:const EdgeInsets.all(18),children:[Row(children:[CircleAvatar(radius:25,child:Icon(widget.icon)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.title,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),Text(widget.subtitle,style:Theme.of(context).textTheme.bodySmall)])),IconButton.filled(onPressed:_add,icon:const Icon(Icons.add))]),if(isMeal)...[const SizedBox(height:18),_MacroSummary(rows:rows,demo:widget.demo)],const SizedBox(height:18),Text(isMeal?'Дневник питания':'Записи',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:8),if(loading)const Center(child:CircularProgressIndicator())else if(rows.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[Icon(widget.icon,size:34,color:Theme.of(context).colorScheme.secondary),const SizedBox(height:8),const Text('Пока здесь пусто'),const Text('Нажми «+», чтобы добавить первую запись.')])) )else ...rows.asMap().entries.map((e){final row=e.value;final payload=widget.demo?row:(row['payload'] as Map<String,dynamic>? ?? {});return Card(child:ListTile(leading:Checkbox(value:payload['done']==true,onChanged:(_)=>_toggle(e.key)),title:Text('${payload['title']??'Без названия'}',style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text('${payload['detail']??''}'),trailing:widget.kind=='workout'?const Icon(Icons.fitness_center_outlined):null));}),if(widget.kind=='workout')... [const SizedBox(height:16),Text('Поддерживаемые направления',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:8),const Wrap(spacing:8,runSpacing:8,children:[_SportChip('Силовые'),_SportChip('Бег'),_SportChip('Велоспорт'),_SportChip('Плавание'),_SportChip('Футбол'),_SportChip('Баскетбол'),_SportChip('Теннис'),_SportChip('Единоборства'),_SportChip('Йога'),_SportChip('Ходьба')])]]);}
}

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.demo, required this.demoEntries});
  final bool demo;
  final Map<String, List<Map<String, dynamic>>> demoEntries;
  @override State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  static const sections = ['Обзор', 'Задания', 'Предметы', 'Заметки', 'Карточки'];
  int section = 0;
  List<Map<String, dynamic>> rows = [];
  bool loading = true;
  StreamSubscription? subscription;
  final search = TextEditingController();
  Timer? pomodoro;
  int secondsLeft = 25 * 60;
  bool running = false;
  String get clock => '${(secondsLeft ~/ 60).toString().padLeft(2,'0')}:${(secondsLeft % 60).toString().padLeft(2,'0')}';

  @override void initState() { super.initState(); _load(); if (!widget.demo) { subscription = db!.from('entries').stream(primaryKey:['id']).eq('kind','study').listen((data) { if (mounted) setState(() { rows = data; loading = false; }); }); } }
  Future<void> _load() async { if (widget.demo) { rows = List<Map<String,dynamic>>.from(widget.demoEntries['study'] ?? []); } else { try { rows = await db!.from('entries').select().eq('kind','study').order('created_at',ascending:false); } catch (_) {} } if (mounted) setState(() => loading=false); }
  Map<String,dynamic> payload(Map<String,dynamic> row) => widget.demo ? row : Map<String,dynamic>.from(row['payload'] as Map? ?? {});
  Future<void> _save(Map<String,dynamic> data) async {
    final row = {...data, 'created_at':DateTime.now().toIso8601String(), 'done':false};
    if (widget.demo) { setState(() { rows.insert(0,row); widget.demoEntries['study']=rows; }); }
    else { try { await db!.from('entries').insert({'user_id':db!.auth.currentUser!.id,'kind':'study','payload':row}); } catch (e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Не удалось сохранить: $e'))); } }
  }
  Future<void> _toggle(Map<String,dynamic> row) async {
    final next = {...payload(row), 'done': !(payload(row)['done']==true)};
    if (widget.demo) { setState(() { row['done']=next['done']; }); }
    else { await db!.from('entries').update({'payload':next}).eq('id',row['id']); }
  }
  Future<void> _add(String type) async {
    final title=TextEditingController(), detail=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(switch(type){'task'=>'Новое задание','subject'=>'Новый предмет','note'=>'Новая заметка','flashcard'=>'Карточка для повторения',_=>'Новая запись'}),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:title,decoration:InputDecoration(labelText:type=='flashcard'?'Вопрос':type=='subject'?'Название предмета':'Название')),const SizedBox(height:10),TextField(controller:detail,maxLines:type=='note'?5:3,decoration:InputDecoration(labelText:type=='flashcard'?'Ответ':type=='task'?'Описание / срок':'Описание'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Отмена')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Добавить'))]));
    if(ok==true && title.text.trim().isNotEmpty) await _save({'type':type,'title':title.text.trim(),'detail':detail.text.trim()});
    title.dispose(); detail.dispose();
  }
  void _startTimer() { if(running){pomodoro?.cancel();setState(()=>running=false);return;} setState(()=>running=true); pomodoro=Timer.periodic(const Duration(seconds:1),(t){if(!mounted)return;if(secondsLeft<=1){t.cancel();setState(() { secondsLeft=25*60; running=false; });ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Фокус-сессия завершена. Отличная работа!')));}else{setState(()=>secondsLeft--);}}); }
  @override void dispose(){subscription?.cancel();pomodoro?.cancel();search.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final theme=Theme.of(context); final tasks=rows.where((r)=>payload(r)['type']=='task'||payload(r)['type']==null).toList(); final done=tasks.where((r)=>payload(r)['done']==true).length;
    final filtered=rows.where((r){final p=payload(r);final type=switch(section){2=>'subject',3=>'note',4=>'flashcard',_=>null};return (type==null || p['type']==type) && ('${p['title']??''} ${p['detail']??''}').toLowerCase().contains(search.text.toLowerCase());}).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(18,12,18,30),children:[
      Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Учебное пространство',style:theme.textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:4),Text('Учись в своём ритме и отслеживай прогресс',style:theme.textTheme.bodySmall)])),IconButton.filledTonal(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AiPage(demo:widget.demo, contextHint:'Ты учебный ИИ-репетитор VITALIFE. Помогай разбирать темы пошагово, подбирать уровень объяснения, создавать планы подготовки, тесты и карточки. Если пользователь прислал конспект или текст, опирайся на него и не выдумывай факты. Для тестов сначала задавай вопросы, затем проверяй ответы и объясняй ошибки.'))),icon:const Icon(Icons.auto_awesome_outlined),tooltip:'ИИ-репетитор')]),
      const SizedBox(height:16),
      Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Твой учебный прогресс',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:5),Text('${tasks.length-done} заданий осталось',style:theme.textTheme.bodySmall)])),Text('${tasks.isEmpty?0:(done*100/tasks.length).round()}%',style:theme.textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800,color:theme.colorScheme.primary))]),const SizedBox(height:14),ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:tasks.isEmpty?0:done/tasks.length,minHeight:9)),const SizedBox(height:14),Row(children:[_StudyMetric(icon:Icons.menu_book_outlined,label:'Предметы',value:'${rows.where((r)=>payload(r)['type']=='subject').length}'),const SizedBox(width:20),_StudyMetric(icon:Icons.task_alt,label:'Выполнено',value:'$done'),const SizedBox(width:20),_StudyMetric(icon:Icons.style_outlined,label:'Карточки',value:'${rows.where((r)=>payload(r)['type']=='flashcard').length}')])]))),
      const SizedBox(height:16),
      SegmentedButton<int>(showSelectedIcon:false,segments:const [ButtonSegment(value:0,label:Text('Обзор')),ButtonSegment(value:1,label:Text('Задания')),ButtonSegment(value:2,label:Text('Предметы')),ButtonSegment(value:3,label:Text('Ещё'))],selected:{section==0?0:section==1?1:section==2?2:3},onSelectionChanged:(v)=>setState(()=>section=v.first==3?3:v.first)),
      if(section==3) Padding(padding:const EdgeInsets.only(top:10),child:Wrap(spacing:8,children:[ChoiceChip(label:const Text('Заметки'),selected:section==3,onSelected:(_)=>setState(()=>section=3)),ChoiceChip(label:const Text('Карточки'),selected:section==4,onSelected:(_)=>setState(()=>section=4))])),
      if(section==0)...[
        const SizedBox(height:16),Text('Быстрые действия',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:8),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,mainAxisSpacing:8,crossAxisSpacing:8,childAspectRatio:2.4,children:[_StudyAction(icon:Icons.add_task,label:'Добавить задание',onTap:()=>_add('task')),_StudyAction(icon:Icons.library_add_outlined,label:'Добавить предмет',onTap:()=>_add('subject')),_StudyAction(icon:Icons.note_add_outlined,label:'Новая заметка',onTap:()=>_add('note')),_StudyAction(icon:Icons.style_outlined,label:'Создать карточку',onTap:()=>_add('flashcard'))]),
        const SizedBox(height:18),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[Row(children:[const Icon(Icons.timer_outlined),const SizedBox(width:8),Expanded(child:Text('Фокус-сессия · Pomodoro',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700))),Text(clock,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))]),const SizedBox(height:10),LinearProgressIndicator(value:1-secondsLeft/(25*60)),const SizedBox(height:10),Row(children:[TextButton(onPressed:()=>setState(()=>secondsLeft=25*60),child:const Text('Сбросить')),const Spacer(),FilledButton.icon(onPressed:_startTimer,icon:Icon(running?Icons.pause:Icons.play_arrow),label:Text(running?'Пауза':'Начать'))])]))),
        const SizedBox(height:16),Text('Ближайшие задания',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:8),...tasks.take(4).map((r)=>_StudyRow(row:r,data:payload(r),onToggle:()=>_toggle(r))),
      ] else if(section==1 || section==2 || section==3 || section==4)...[
        const SizedBox(height:12),TextField(controller:search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Поиск по учебным материалам')),const SizedBox(height:8),
        Row(children:[Expanded(child:Text(switch(section){1=>'Все задания',2=>'Мои предметы',3=>'Заметки',_=>'Карточки для повторения'},style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700))),IconButton.filledTonal(onPressed:()=>_add(switch(section){1=>'task',2=>'subject',3=>'note',_=>'flashcard'}),icon:const Icon(Icons.add))]),
        if(loading)const Center(child:Padding(padding:EdgeInsets.all(24),child:CircularProgressIndicator())) else if(filtered.isEmpty)Card(child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[Icon(switch(section){2=>Icons.menu_book_outlined,3=>Icons.sticky_note_2_outlined,4=>Icons.style_outlined,_=>Icons.task_alt},size:34,color:theme.colorScheme.secondary),const SizedBox(height:8),const Text('Пока ничего нет'),const Text('Добавь первую запись — она появится здесь.')])) ) else ...filtered.map((r)=>_StudyRow(row:r,data:payload(r),onToggle:()=>_toggle(r),showCheck:section==1)),
      ],
      const SizedBox(height:18),OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AiPage(demo:widget.demo, contextHint:'Ты учебный ИИ-репетитор VITALIFE. Помогай разбирать темы пошагово, подбирать уровень объяснения, создавать планы подготовки, тесты и карточки. Если пользователь прислал конспект или текст, опирайся на него и не выдумывай факты. Для тестов сначала задавай вопросы, затем проверяй ответы и объясняй ошибки.'))),icon:const Icon(Icons.auto_awesome),label:const Text('Попросить ИИ объяснить тему или составить тест')),
    ]);
  }
}

class _StudyMetric extends StatelessWidget{const _StudyMetric({required this.icon,required this.label,required this.value});final IconData icon;final String label,value;@override Widget build(BuildContext context)=>Expanded(child:Row(children:[Icon(icon,size:17,color:Theme.of(context).colorScheme.primary),const SizedBox(width:5),Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontWeight:FontWeight.w800)),Text(label,style:Theme.of(context).textTheme.labelSmall,overflow:TextOverflow.ellipsis)]))]));}
class _StudyAction extends StatelessWidget{const _StudyAction({required this.icon,required this.label,required this.onTap});final IconData icon;final String label;final VoidCallback onTap;@override Widget build(BuildContext context)=>Card(child:InkWell(borderRadius:BorderRadius.circular(20),onTap:onTap,child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:8),Expanded(child:Text(label,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12)))]))));}
class _StudyRow extends StatelessWidget{const _StudyRow({required this.row,required this.data,required this.onToggle,this.showCheck=false});final Map<String,dynamic> row,data;final VoidCallback onToggle;final bool showCheck;@override Widget build(BuildContext context){final type=data['type'];final icon=switch(type){'subject'=>Icons.menu_book_outlined,'note'=>Icons.sticky_note_2_outlined,'flashcard'=>Icons.style_outlined,_=>Icons.assignment_outlined};return Card(child:ListTile(leading:showCheck?Checkbox(value:data['done']==true,onChanged:(_)=>onToggle()):CircleAvatar(backgroundColor:Theme.of(context).colorScheme.secondaryContainer,child:Icon(icon,color:Theme.of(context).colorScheme.onSecondaryContainer)),title:Text('${data['title']??'Без названия'}',style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text('${data['detail']??''}',maxLines:2,overflow:TextOverflow.ellipsis),trailing:type=='flashcard'?const Icon(Icons.flip_to_front_outlined):null,onTap:type=='flashcard'?()=>showDialog(context:context,builder:(_)=>AlertDialog(title:Text('${data['title']}'),content:Text('${data['detail']??'Ответ не добавлен'}'),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Закрыть'))])):null));}}

class _SportChip extends StatelessWidget{const _SportChip(this.label);final String label;@override Widget build(BuildContext context)=>Chip(label:Text(label));}
class _MacroSummary extends StatelessWidget{const _MacroSummary({required this.rows,required this.demo});final List<Map<String,dynamic>> rows;final bool demo;@override Widget build(BuildContext context){double kcal=0,p=0,f=0,c=0;for(final r in rows){final m=demo?r:(r['payload'] as Map<String,dynamic>? ?? {});double n(String key)=>double.tryParse('${m[key]??0}')??0;kcal+=n('calories');p+=n('protein');f+=n('fat');c+=n('carbs');}return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Итого за день',style:Theme.of(context).textTheme.titleSmall),const SizedBox(height:4),Text('${kcal.round()} ккал',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:12),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[_MacroLabel('Белки','${p.round()} г'),_MacroLabel('Жиры','${f.round()} г'),_MacroLabel('Углеводы','${c.round()} г')]),const SizedBox(height:8),Text('Вводи значения с упаковки или из проверенного источника. Расчёт суммирует только добавленные записи.',style:Theme.of(context).textTheme.bodySmall)])));}}
class _MacroLabel extends StatelessWidget{const _MacroLabel(this.name,this.value);final String name,value;@override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name,style:Theme.of(context).textTheme.bodySmall),Text(value,style:const TextStyle(fontWeight:FontWeight.w700))]);}

class ProgressPage extends StatelessWidget {const ProgressPage({super.key,required this.demo,required this.demoEntries});final bool demo;final Map<String,List<Map<String,dynamic>>> demoEntries;@override Widget build(BuildContext context){final done=demoEntries.values.expand((e)=>e).where((e)=>e['done']==true).length;return ListView(padding:const EdgeInsets.all(18),children:[Text('Твой прогресс',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:6),const Text('Сводка активности и личных целей.'),const SizedBox(height:18),GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.35,children:[_StatCard(label:'Уровень',value:'1',icon:Icons.bolt),_StatCard(label:'XP',value:'0',icon:Icons.stars_outlined),_StatCard(label:'Выполнено',value:demo?'$done':'—',icon:Icons.task_alt),_StatCard(label:'Серия дней',value:'0',icon:Icons.local_fire_department_outlined)]),const SizedBox(height:18),Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Твои достижения',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),const SizedBox(height:12),const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.flag_outlined),title:Text('Первый шаг'),subtitle:Text('Создай первую привычку или тренировку.'))])))]);}}
class _StatCard extends StatelessWidget{const _StatCard({required this.label,required this.value,required this.icon});final String label,value;final IconData icon;@override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Icon(icon,color:Theme.of(context).colorScheme.primary),Text(value,style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),Text(label,style:Theme.of(context).textTheme.bodySmall)])));}

class AiPage extends StatefulWidget{const AiPage({super.key,required this.demo,this.contextHint='VITALIFE: habits, study, sports and nutrition assistant'});final bool demo;final String contextHint;@override State<AiPage> createState()=>_AiPageState();}
class _AiPageState extends State<AiPage>{final input=TextEditingController();final messages=<Map<String,String>>[{'role':'assistant','text':'Привет! Я VITALIFE AI. Могу помочь спланировать учёбу, тренировку, привычки или разобраться с питанием. Что хочешь улучшить?'}];bool busy=false;
Future<void> send()async{final q=input.text.trim();if(q.isEmpty)return;setState((){messages.add({'role':'user','text':q});input.clear();busy=true;});try{if(widget.demo){await Future<void>.delayed(const Duration(milliseconds:500));messages.add({'role':'assistant','text':'Это демонстрационный режим. Подключи Supabase и настрой серверную функцию ИИ, чтобы получать персональные ответы. Пока могу помочь сформулировать цель и разбить её на небольшие шаги.'});}else{final result=await db!.functions.invoke('ai-assistant',body:{'message':q,'context':widget.contextHint});final data=result.data;messages.add({'role':'assistant','text':data is Map && data['reply']!=null?'${data['reply']}':'Ответ получен в неизвестном формате.'});}}catch(e){messages.add({'role':'assistant','text':'Не удалось связаться с ИИ. Проверь настройки функции и попробуй позже.'});}finally{if(mounted)setState(()=>busy=false);}}
@override void dispose(){input.dispose();super.dispose();}
@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('VITALIFE AI')),body:Column(children:[Expanded(child:ListView(padding:const EdgeInsets.all(16),children:messages.map((m)=>Align(alignment:m['role']=='user'?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(14),constraints:const BoxConstraints(maxWidth:340),decoration:BoxDecoration(color:m['role']=='user'?Theme.of(context).colorScheme.primaryContainer:Theme.of(context).cardColor,borderRadius:BorderRadius.circular(18)),child:Text(m['text']!)))).toList())),if(busy)const LinearProgressIndicator(),SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:input,onSubmitted:(_)=>send(),decoration:const InputDecoration(hintText:'Напиши сообщение…'))),const SizedBox(width:8),IconButton.filled(onPressed:busy?null:send,icon:const Icon(Icons.send))])))]));}

class SetupDialog extends StatelessWidget{const SetupDialog({super.key});@override Widget build(BuildContext context)=>AlertDialog(title:const Text('Подключение облака'),content:const Text('1. Создай проект Supabase.\n2. Выполни SQL из supabase/migrations.\n3. Скопируй Project URL и Publishable key.\n4. Добавь их в GitHub Actions Secrets и Variables.\n5. Собери APK или Web.\n\nПодробная инструкция находится в README.md.'),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Понятно'))]);}
