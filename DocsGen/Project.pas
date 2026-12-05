namespace DocsGen;

interface

uses
  System.Collections.Generic,
  System.Linq,
  System.IO,
  System.Data,
  System.Text;

type
  FileTocNode = public class
  public

    property Parent: FileTocNode;
    property ID: String;
    property Value: String;
    property Items: List<FileTocNode> := new List<FileTocNode>; readonly;
  end;

  MyNameValueCollection = public class(System.Collections.Specialized.NameValueCollection, DotLiquid.IIndexable)
  public

    method ContainsKey(key: Object): Boolean;
    property Item[key: Object]: Object read inherited Item[key:ToString];
  end;

  Project = public class(DotLiquid.FileSystems.IFileSystem)
  private

    class method MatchString(aMatch, aStr: String): Boolean;
    begin
      aMatch := "^"+System.Text.RegularExpressions.Regex.Escape(aMatch).Replace("\*", ".*")+"$";
      exit System.Text.RegularExpressions.Regex.Match(aStr, aMatch).Success;
    end;

    method ExpandFiles(s: String): sequence of String; iterator;

    method get_Missing: String;
    method get_Broken: String;
    method get_HRefs: String;
    method get_Flags: String;
    method get_Keywords: String;
    method AppendSingleFileContent(aToc: TocEntry; sb: StringBuilder);
    method AppendMarkdownNavigation(aEntry: TocEntry; aContent: StringBuilder; aVisited: HashSet<String>; aBaseURL: String);
    class var MarkdownTokens: System.Text.RegularExpressions.Regex := new System.Text.RegularExpressions.Regex(
      '(?m)^[ ]{0,3}(?<fence>`{3,}|~{3,})[^\n]*\n(?s:.*?)(?:^[ ]{0,3}\k<fence>[`~]*[ \t]*\r?$|\z)'+
      '|^(?: {4}|\t)[^\n]*|(?<ticks>`+)(?!`)(?s:.*?)(?<!`)\k<ticks>(?!`)'+
      '|<!--(?s:.*?)-->|<(?<literal>pre|code|script|style)\b[^>]*>(?s:.*?)</\k<literal>\s*>'+
      '|<a\s+[^<>]*?\bhref\s*=\s*(?<quote>["''])(?<url>[^"''<>]+)\k<quote>'+
      '|(?:\]\(\s*|^[ ]{0,3}\[(?!\^)[^\]\n]+\]:[ \t]*)(?:<(?<url>[^<>\n]+)>|(?<url>(?:[^\s()<>]|\([^()\s]*\))+))',
      System.Text.RegularExpressions.RegexOptions.IgnoreCase or System.Text.RegularExpressions.RegexOptions.Compiled);
    method MarkdownDestination(aURL: String): String;
    method PageMarkdown(aResolved: String): String;
    field fOutputDirectory: String;
    method AppendMarkdownPage(aFile: ProjectFile; aContent: StringBuilder; aVisited: HashSet<String>; aBaseURL: String);
    method get_Review: String;
    method WriteToc(sb: StringBuilder; atoc: FileTocNode);
    method AddToToc(aHeadingLevel: Integer; var aIndex: Integer; aTarget: FileTocNode; aMax: Integer);
    method GenerateToc: String;
    class method GetHeadingLevel(s: String): Integer;
    method ProcessContent(fs: StreamWriter; aInput: String);
    method CopyFile(a, b: String; aAlways: Boolean := false);
    method CopyThemeResource(aResource, aOutputFile: String);
    method EmbeddedThemeResourceName(aResource: String): String;
    method EffectiveFullFN(aFile: ProjectFile): String;
    method ResolveRelativeURL(aBaseRelativeFN, aURL: String): String;
    method ResolveMountedStaticFile(aURL: String): String;
    method ResolveIncludedStaticFile(aTemplateRelativeFN, aURL: String): String;
    method MakeCurrentRelativeURL(aTargetSitePath: String): String;
    method NavigationChildBase(aFile: ProjectFile): String;
    method TryResolveProjectFileURL(aPath: String; out aURL: String): Boolean;
    method AdjustIncludedHtmlImageURLs(aInput, aTemplateRelativeFN: String): String;
    method AdjustHtmlImageURLs(aInput: String): String;
    method MountedRelativeFN(aParentFile: ProjectFile; aSourceRelativeFN, aMountTarget: String): String;
    method ResolveSitePath(aParentFile: ProjectFile; aPath: String): String;
    method ResolveMountSource(aFile: ProjectFile; aPath: String): String;
    method MaterializeMountedFile(aSourceRelativeFN, aTargetRelativeFN: String; aFromFile: ProjectFile; aFlags: HashSet<String> := nil): ProjectFile;
    method MaterializeMountedFolder(aSourceRelativeFolder, aTargetRelativeFolder: String; aFromFile: ProjectFile; aFlags: HashSet<String> := nil): ProjectFile;
    method BuildMountedNavigation(aParent: TocEntry; aFile: ProjectFile; aMount: String; aFlags: HashSet<String>);
    method BuildNavigationEntry(aParent: TocEntry; aFile: ProjectFile; aIndex: String; aHidden: Boolean);
    fPath: String;
      fOverrides: Dictionary<String, String>;
      fHeadings: List<&Tuple<String, String, String>> := new List<&Tuple<String, String, String>>;
      fFiles: Dictionary<String, ProjectFile> := new Dictionary<String, ProjectFile>;
      fLogger: ILogger;
      fContext: Context;
      fIndexer: Indexer;
      fNavGuard: HashSet<String> := new HashSet<String>;
      fVisitedMounts := new HashSet<String>;
      fExcludedMountedPages := new HashSet<String>;
      fSelectedNavigation := new HashSet<String>;
      fNavigationSignature: String;
    method ExcludeNavigation(aFile: ProjectFile; aEntry: String);
    method MarkNavigationUpdated(aFile: ProjectFile);
    fBeforeRefresh: Integer;
      fBackgroundWait: System.Threading.AutoResetEvent;
      fBackgroundList: Queue<ProjectFile>;
      fReview: String;
      fTemplateFiles: Dictionary<String, Tuple<DateTime, String>> := new Dictionary<String, Tuple<DateTime, String>>;
      fUnknownTargets: Dictionary<String, HashSet<String>> := new Dictionary<String, HashSet<String>>;
      fHrefs: Dictionary<String, HashSet<String>> := new Dictionary<String, HashSet<String>>;
      fKnownHrefs: Dictionary<String, HashSet<String>> := new Dictionary<String, HashSet<String>>;
      fBuiltinTheme: String;
    method GetCachedTemplateFile(s: String): String;
    method ReadTemplateFile(acontext: DotLiquid.Context; templateName: String): String;

  protected

    method ReadSettings(aFN: String; aOverrides: Dictionary<String, String> := nil);

  public

    class constructor;
    class method StripHtml(s: String): String;
    [Lazy]
      class property StandardThemePath: String := Path.Combine(Path.GetDirectoryName(typeOf(Project).Assembly.Location), '../themes/');
    method AppendUnknownTarget(aTarget, aFrom: String);
    method AddHRef(aTarget, aFrom: String);
    method Refresh;
    method AdjustURL(s: String): String;
    property Logger: ILogger read fLogger;
    constructor(aLogger: ILogger; aPath: String; aOverrides: Dictionary<String, String> := nil);

    property Files: Dictionary<String, ProjectFile> read fFiles;

    method EditorSource(aFile: ProjectFile): String;
    begin
      exit Path.GetFullPath(EffectiveFullFN(aFile));
    end;

    event FileUpdated: Action<String, String>; // relative fn, output filename

    method GetDB(s: String): IDbConnection;
    method CreateDashIndex(aFN: String);
    method BuildHelpDB(aFN, aTargetURL, aIcon: String);
    method ExecuteSQLCommand(aConn: IDbConnection; aTrans: IDbTransaction; aCMD: String; aNames: array of String := nil; aValues: array of Object := nil; aLastInsertId: Boolean := false): Int64;
    property Context: Context read fContext;
    property Output: String read Settings.Get('output').IfNullOrEmpty('_site');
    property theme: String read Settings.Get('theme').IfNullOrEmpty('{builtin}/default');
    property ProjectPath: String read fPath;
    property title: String;
    property fullfilename: Boolean;
    property ThemePath: String; // resolved
    property edit: Boolean read Settings.Get('edit').IfNullOrEmpty('false') = 'true';
    property singlefile: Boolean read Settings.Get('singlefile').IfNullOrEmpty('false') = 'true';
    [LazyAspect]
      property singlefileskip: HashSet<String> := new HashSet<String>(Settings.Get('singlefile-skip').IfNullOrEmpty('').Replace('\', '/').Split([',', ';'], StringSplitOptions.RemoveEmptyEntries), StringComparer.InvariantCultureIgnoreCase);
    property generatesearch: Boolean read Settings.Get('generatesearch').IfNullOrEmpty('false') = 'true';

    property Keywords: String read get_Keywords;
    property Settings: MyNameValueCollection := new MyNameValueCollection;
    //property ResourceDirs: List<String> := new List<String>; readonly;
    property ThemeResources: List<String> := new List<String>; readonly;
    property ThemeFiles: Dictionary<String, String> := new Dictionary<String, String>; readonly;
    property OtherFiles: List<String> := new List<String>; readonly;
    property OtherFilesDict: HashSet<String> := new HashSet<String>; readonly;

    method OpenThemeResource(aResource: String): Stream;
    method LoadTheme;
    method Build;
    method BuildSingleFile(aOut: String);
    method BuildMarkdown(aFilename: String := nil; aBaseURL: String := nil);
    method BuildNavRoot;
    property Review: String read get_Review;
    property &Flags: String read get_Flags;
    property Missing: String read get_Missing;
    property Broken: String read get_Broken;
    property HRefs: String read get_HRefs;

    method BeginRefresh;
    method BackgroundGenerate;
    method BackgroundGenerate(pf: ProjectFile);
    method BuildIfNeeded(aFile: ProjectFile);
    method InvalidateIncludedFiles(aFile: ProjectFile);
    method GenerateFile(aFile: ProjectFile);
    method BuildNavigation(aParent: TocEntry; aFile: ProjectFile);
    method FindFiles(aRoot, aStart: String);
    method LoadFileHeader(aFile: ProjectFile);
    method RenderMarkdown(aSource: String): String;
    [Lazy]
      property BaseTemplate: DotLiquid.Template := DotLiquid.Template.Parse(ThemeFiles['base.html']);
    [Lazy]
      property SingleFileTemplate: DotLiquid.Template := DotLiquid.Template.Parse(ThemeFiles['singlefile.html']);
  end;

  Context = public class
  private

    method get_next_page: TocEntry;
    method get_previous_page: TocEntry;
    method get_extra_javascript: List<String>;
    method get_extra_css: List<String>;
    method get_pathdown: sequence of TocEntry;

  public

    class method ResolvePath(s: String): String;
    property _Project: Project;
    property CurrentFile: ProjectFile;
    property SingleFile: Boolean;

    method MakeRelative(s: String): String;
    method MakeAbsolute(s: String): String;
    property page_title: String read
      if not String.IsNullOrEmpty(CurrentFile.Properties['page_title']) then CurrentFile.Properties['page_title'] else
      CurrentFile.Title;

    property base_url: String read
      if CurrentFile.Absolute then '' else MakeRelative('/');
    property homepage_url: String read MakeRelative(if _Project.fullfilename then '/index.html' else '/');
    property content: String;
    property local_url: String read 'file://'+CurrentFile.FullFN.Replace('\', '/');
    property relative_path: String read CurrentFile.RelativeFN.Replace('\', '/');
    property lastupdateticks: Int64 read CurrentFile.UpdateDate.Ticks;
    property lastupdate: String read CurrentFile.LoadDate.ToString('yyyy-MM-dd hh:mm:ss');
    property page_url: String read CurrentFile.TargetURL;
    property file: MyNameValueCollection read CurrentFile.Properties;
    [Lazy]
      property edit: Boolean := _Project.edit;

    property showedit: Boolean read edit;
    property project: MyNameValueCollection read _Project.Settings;
    property pathdown: sequence of TocEntry read get_pathdown;
    property extra_css: List<String> read get_extra_css;
    property extra_javascript: List<String> read get_extra_javascript;

    property nav: List<TocEntry> := new List<TocEntry>;
    property next_page: TocEntry read get_next_page;
    property previous_page: TocEntry read get_previous_page;
  end;

  [DotLiquid.LiquidType(['title', 'url', 'visible', 'children', 'active', 'tocclasses', 'title_prefix', 'title_suffix', 'seperatorafter', 'reviewstatus', 'reviewparameter'])]
  TocEntry = public class
  private

    fFile: ProjectFile;
      fContext: Context;
      fParent: TocEntry;

  public

    constructor(aParent: TocEntry; aContext: Context; aFile: ProjectFile);
    property File: ProjectFile read fFile;
    property Parent: TocEntry read fParent;
    property visible: Boolean read active or children.Any(a -> a.active or a.children.Any(b -> b.active or b.children.Any(c -> c.active or c.children.Any(d -> d.active))));
    property title: String;
    property anchor: String;
    property url: String read fContext.MakeRelative(fFile.TargetURL)+if anchor = '#' then '' else anchor;
    property children: List<TocEntry> := new List<TocEntry>; readonly;
    property tocclasses: String read fFile.Properties['tocclasses'];
    property title_suffix: String read fFile.Properties['title_suffix'];
    property title_prefix: String read
      if fContext._Project.edit then RenderStatus else fFile.Properties['title_prefix'];
    property seperatorafter: Boolean;
    property reviewstatus: String read fFile.reviewstatus;
    property reviewparameter: String read fFile.reviewparameter;

    method RenderStatus: String;

    property active: Boolean read((fContext.CurrentFile = fFile) and not url.Contains('#')) or
      (fContext.MakeAbsolute(coalesce(fContext.CurrentFile.Properties['parentindex'], '')) = File.RelativeFN.Replace('\', '/'));
  end;

  FileFormat = public(
    Markdown);

  ProjectFile = public class
  private

  public
    // used for rebuilding in serve mode
    property BuildDate: DateTime;
    property Touched: Boolean;
    property LoadDate: DateTime;
    property IncludeUpdateDate: DateTime;
    property UpdateDate: DateTime read if IncludeUpdateDate > LoadDate then IncludeUpdateDate else LoadDate;
    property IncludeDates: Dictionary<String, DateTime> := new Dictionary<String, DateTime>; readonly;
    property SourceFullFN: String;
    property MountedFrom: String;
    property NavigationFlags := new HashSet<String>(StringComparer.OrdinalIgnoreCase); readonly;
    // /

    property FullFN: String;
    property RelativeFN: String;
    property Format: FileFormat;

    property Content: String;
    property TargetFN: String;
    property TargetURL: String;
    property Toc: TocEntry;
    property IncludeFile: Boolean;
    property Hidden: Boolean read Properties['hidden'] in ['1', 'true'];
    property Title: String read Properties['title'];
    property Absolute: Boolean read Properties['absolute'] in ['1', 'true'];
    property Properties: MyNameValueCollection := new MyNameValueCollection; readonly;
    property reviewstatus: String read coalesce(Properties['status']:Split([':', ',', ' '], 2).FirstOrDefault().Trim.ToLowerInvariant, '');
    property reviewparameter: String read coalesce(Properties['status']:Split([':', ',', ' '], 2).Skip(1).FirstOrDefault():Trim:ToLowerInvariant, '');
  end;

  NavigationSpec = class
  public

    property Text: String;
    property Terms := new List<String>; readonly;
    property AddedFlags := new HashSet<String>(StringComparer.OrdinalIgnoreCase); readonly;

    class method Parse(aText: String): NavigationSpec;
    begin
      result := new NavigationSpec(Text := aText.Trim);
      var lCondition := System.Text.RegularExpressions.Regex.Match(result.Text, '\s+\?\s*');
      if lCondition.Success then begin
        var lTerms := result.Text.Substring(lCondition.Index+lCondition.Length).Split([',']);
        for each lTerm in lTerms do begin
          var lValue := lTerm.Trim;
          var lName := if lValue.StartsWith('!') then lValue.Substring(1) else lValue;
          ValidateFlag(lName, aText);
          result.Terms.Add(lValue);
        end;
        result.Text := result.Text.Substring(0, lCondition.Index).TrimEnd;
      end;
      var lFlags := System.Text.RegularExpressions.Regex.Match(result.Text, '\s+:\s*');
      if lFlags.Success then begin
        if not result.Text.StartsWith('@mount ') then
          raise new ArgumentException('Only mount entries can supply flags: '+aText);
        for each lFlag in result.Text.Substring(lFlags.Index+lFlags.Length).Split([',']) do begin
          var lValue := lFlag.Trim;
          ValidateFlag(lValue, aText);
          result.AddedFlags.Add(lValue);
        end;
        result.Text := result.Text.Substring(0, lFlags.Index).TrimEnd;
      end;
    end;

    class method ValidateFlag(aFlag, aEntry: String);
    begin
      if not System.Text.RegularExpressions.Regex.IsMatch(aFlag, '^[a-zA-Z0-9_.-]+$') then
        raise new ArgumentException('Invalid navigation flag in: '+aEntry);
    end;

    method Matches(aFlags: HashSet<String>): Boolean;
    begin
      if Terms.Count = 0 then
        exit true;
      for each lTerm in Terms do begin
        if lTerm.StartsWith('!') then begin
          if not aFlags.Contains(lTerm.Substring(1)) then
            exit true;
        end
        else if aFlags.Contains(lTerm) then begin
          exit true;
        end;
      end;
      result := false;
    end;

  end;

  ChildPages = public class(DotLiquid.Tag)
  private

    fGroup: String;

  public

    method Initialize(tagName, markup: String; tokens: List<String>); override;
    method Render(context: DotLiquid.Context; &result: TextWriter); override;
  end;

  Todo = public class(DotLiquid.Tag)
  private

    fValue: String;

  public

    method Initialize(tagname, markup: String; tokens: List<String>); override;
    method Render(context: DotLiquid.Context; &result: TextWriter); override;
  end;

  Lightbox = public class(DotLiquid.Tag)
  private

    fTitle,
      fImg,
      fTarget: String;

  public

    method Initialize(tagName: String; markup: String; tokens: List<String>); override;
    method Render(context: DotLiquid.Context; &result: TextWriter); override;
  end;

  Resolve = public class(DotLiquid.Tag)
  private

    fValue: String;

  public

    method Initialize(tagName: String; markup: String; tokens: List<String>); override;
    method Render(context: DotLiquid.Context; &result: TextWriter); override;
  end;

  MyFilters = public static class
  private

  public

    class method Markdown(ctx: DotLiquid.Context; md: String): String;
  end;

extension method Dictionary<TKey, TValue>.Get(s: TKey): TValue;
extension method String.IfNullOrEmpty(NewVal: String): String;

implementation

uses
  System.Threading.Tasks;

extension method String.IfNullOrEmpty(NewVal: String): String;
begin
  if String.IsNullOrEmpty(self) then
    exit NewVal;
  exit self;
end;

extension method Dictionary<TKey, TValue>.Get(s: TKey): TValue;
begin
  self.TryGetValue(s, out result);
end;

constructor Project(aLogger: ILogger; aPath: String; aOverrides: Dictionary<String, String> := nil);
begin
  fLogger := aLogger;
  fOverrides := aOverrides;
  if not Directory.Exists(aPath) then
    raise new ArgumentException('Invalid path: '+aPath);
  fPath := aPath;
  var lSettings :=
    Path.Combine(aPath, '_config');
  if not File.Exists(lSettings) then
    lSettings := Path.Combine(aPath, '_config.yml');
  if not File.Exists(lSettings) then
    raise new ArgumentException('config file missing');
  ReadSettings(lSettings, aOverrides);
  var td := theme;
  if td.StartsWith('{builtin}') then begin
    fBuiltinTheme := td.Substring(9).Replace('\', '/').Trim(['/']);
    if length(fBuiltinTheme) = 0 then
      fBuiltinTheme := 'default';
    ThemePath := Path.GetFullPath(Path.Combine(StandardThemePath, fBuiltinTheme));
  end
  else begin
    if not Path.IsPathRooted(td) then
      td := Path.Combine(fPath, theme);
    if not td.EndsWith(Path.DirectorySeparatorChar) then
      td := td+Path.DirectorySeparatorChar;
    ThemePath := Path.GetFullPath(td);
  end;
  LoadTheme;

  var lPath := fPath;
  if not lPath.EndsWith(Path.DirectorySeparatorChar) then
    lPath := lPath+Path.DirectorySeparatorChar;
  FindFiles(lPath, lPath);
  for each el in fFiles.ToArray do
    LoadFileHeader(el.Value);
  fContext := new Context(_Project := self);
end;

method Project.ReadSettings(aFN: String; aOverrides: Dictionary<String, String> := nil);
begin
  fLogger.Debug('Loading settings: '+aFN);

  Settings.Clear;
  for each el in File.ReadAllLines(aFN) do begin
    var kv := el.Trim.Split([':'], 2);
    if length(kv) <> 2 then
      continue;
    var lVal := kv[1].TrimStart;
    if lVal.StartsWith('"') and lVal.EndsWith('",') and (lVal.Length > 2) then
      lVal := lVal.Substring(1, lVal.Length-3)
    else if lVal.StartsWith('"') and lVal.EndsWith('"') and (lVal.Length > 1) then
      lVal := lVal.Substring(1, lVal.Length-2);
    Settings.Add(kv[0].TrimEnd, lVal);
  end;
  for each el in aOverrides do
    Settings[el.Key] := el.Value;
  fOutputDirectory := Path.TrimEndingDirectorySeparator(Path.GetFullPath(Path.Combine(fPath, Output)));
  var lSource := Path.TrimEndingDirectorySeparator(Path.GetFullPath(fPath));
  if (lSource+Path.DirectorySeparatorChar).StartsWith(fOutputDirectory+Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) then
    raise new ArgumentException('The site output directory must be separate from the documentation sources.');
  title := Settings.Get('title').IfNullOrEmpty('Title');
  fullfilename := Settings.Get('fullfilename').IfNullOrEmpty('').ToLowerInvariant = 'true';
end;

method Project.LoadTheme;
begin
  ThemeFiles.Clear;
  ThemeResources.Clear;
  if length(fBuiltinTheme) > 0 then begin
    var lPrefix := 'themes/'+fBuiltinTheme+'/';
    for each lResourceName in typeOf(Project).Assembly.GetManifestResourceNames.OrderBy(a -> a) do begin
      if not lResourceName.StartsWith(lPrefix) then
        continue;
      var lRelativeFN := lResourceName.Substring(lPrefix.Length);
      if (Path.GetExtension(lRelativeFN) = '.html') and not lRelativeFN.Contains('/') then begin
        using lStream := typeOf(Project).Assembly.GetManifestResourceStream(lResourceName) do
          using lReader := new StreamReader(lStream) do
            ThemeFiles[Path.GetFileName(lRelativeFN)] := lReader.ReadToEnd;
      end
      else
        ThemeResources.Add(lRelativeFN.Replace('/', Path.DirectorySeparatorChar));
    end;
    if not ThemeFiles.ContainsKey('base.html') then
      fLogger.Error('Embedded theme has no base.html: '+fBuiltinTheme);
    exit;
  end;

  for each file in Directory.EnumerateFiles(ThemePath, '*.html') do
    ThemeFiles[Path.GetFileName(file)] := System.IO.File.ReadAllText(file);
  if not ThemeFiles.ContainsKey('base.html') then
    fLogger.Error('Theme has no base.html');
  for each themedir in Directory.EnumerateDirectories(ThemePath) do begin
    for each file in Directory.EnumerateFiles(themedir, '*.*', SearchOption.AllDirectories) do begin
      ThemeResources.Add(file.Substring(ThemePath.Length));
    end;
  end;
end;

method Project.Build;
begin
  BuildNavRoot;

  fNavGuard.Clear;
  var lOut := Path.Combine(fPath, Output);
  for each el in ThemeResources do begin
    CopyThemeResource(el, Path.Combine(lOut, el));
  end;
  var lProjectFavicon := Path.Combine(fPath, 'favicon.ico');
  var lThemeFavicon := Path.Combine('img', 'favicon.ico');
  if File.Exists(lProjectFavicon) then
    CopyFile(lProjectFavicon, Path.Combine(lOut, 'favicon.ico'), true)
  else if ThemeResources.Contains(lThemeFavicon) then
    CopyThemeResource(lThemeFavicon, Path.Combine(lOut, 'favicon.ico'));

  if generatesearch then
    fIndexer := new Indexer;

  for each el in Files do begin
    try
      GenerateFile(el.Value);
    except
      fLogger.Error('Error processing: '+el.Key);
      raise;
    end;
  end;
  if fIndexer <> nil then begin
    if not Directory.Exists(Path.Combine(lOut, 'js')) then
      Directory.CreateDirectory(Path.Combine(lOut, 'js'));

    using sw := new StreamWriter(Path.Combine(lOut, 'js', 'searchindex.js')) do
      fIndexer.GenerateJS(sw);
  end;
  for each el in OtherFiles do begin
    CopyFile(Path.Combine(fPath, el), Path.Combine(lOut, el));
  end;
  if not OtherFilesDict.Contains('llms.txt') then begin
    var lHomepage: ProjectFile;
    var lAlias := Path.Combine(lOut, 'llms.txt');
    if Files.TryGetValue('index.md', out lHomepage) and not lHomepage.Hidden then
      File.Copy(Path.Combine(lOut, 'index.md'), lAlias, true)
    else if File.Exists(lAlias) then
      File.Delete(lAlias);
  end;
  if singlefile then begin
    BuildSingleFile(lOut);
  end;
  if Settings.Get('markdown').IfNullOrEmpty('false') = 'true' then
    BuildMarkdown;
end;

method Project.FindFiles(aRoot, aStart: String);
begin
  for each entry in Directory.GetFiles(aStart) do begin
    var sn := Path.GetFileName(entry);
    if entry.Contains(Path.DirectorySeparatorChar+'.') then
      continue;
    if sn.EndsWith('.md', StringComparison.InvariantCultureIgnoreCase) then begin
      var lVal := entry.Substring(aRoot.Length).Replace('\', '/');
      var pp: ProjectFile;
      if fFiles.TryGetValue(lVal, out pp) then
        pp.Touched := true
      else begin
        var lFile := new ProjectFile(FullFN := entry, IncludeFile := sn.StartsWith('_'), Touched := true, Format := FileFormat.Markdown, RelativeFN := entry.Substring(aRoot.Length));
        Files.Add(lVal, lFile);
      end;
    end
    else begin
      OtherFiles.Add(entry.Substring(aRoot.Length));
      OtherFilesDict.Add(entry.Substring(aRoot.Length).Replace('\', '/'));
    end;
  end;
  for each entry in Directory.GetDirectories(aStart) do begin
    var sn := Path.GetFileName(entry);
    if sn.StartsWith('_') or Path.GetFullPath(entry).Equals(fOutputDirectory, StringComparison.OrdinalIgnoreCase) then
      continue;
    FindFiles(aRoot, entry);
  end;
end;

method Project.LoadFileHeader(aFile: ProjectFile);
begin
  var fn := Path.GetFileNameWithoutExtension(aFile.RelativeFN);
  if fn = 'index' then begin
    aFile.TargetFN := Path.Combine(Path.GetDirectoryName(aFile.RelativeFN), 'index.html');
    aFile.TargetURL := Path.GetDirectoryName(aFile.RelativeFN).Replace('\', '/')+'/';
  end
  else begin
    aFile.TargetFN := Path.Combine(Path.GetDirectoryName(aFile.RelativeFN), fn, 'index.html');
    aFile.TargetURL := Path.Combine(Path.GetDirectoryName(aFile.RelativeFN), fn).Replace('\', '/')+'/';
  end;
  if not aFile.TargetURL.StartsWith('/') then
    aFile.TargetURL := '/'+aFile.TargetURL;
  if fullfilename then
    aFile.TargetURL := aFile.TargetURL+'index.html';

  var lFullFN := EffectiveFullFN(aFile);
  using sr := new StreamReader(lFullFN) do begin
    aFile.LoadDate := File.GetLastWriteTimeUtc(lFullFN);
    fLogger.Debug('Loading '+lFullFN+' from disk');
    aFile.Properties.Clear;
    var lFirstLine := sr.ReadLine;
    if lFirstLine:Trim = '---' then begin
      loop begin
        var s := sr.ReadLine:Trim;
        if (s = nil) or (s.Trim = '---') then
          break;
        var items := s.Split([':'], 2);
        if length(items) <> 2 then
          continue;
        var key := items[0].Trim;
        var value := items[1].Trim;
        if (key = 'index-hidden') then begin
          key := 'index';
          value := '!'+value;
        end;
        if (key = 'mount') then begin
          key := 'index';
          value := '@mount '+value;
        end;
        aFile.Properties.Add(key, value);
      end;
      aFile.Content := sr.ReadToEnd;
    end
    else
      aFile.Content := lFirstLine+#10+sr.ReadToEnd;
  end;
  if aFile.Hidden and not edit then begin
    var lMarkdown := Path.ChangeExtension(Path.Combine(fOutputDirectory, aFile.TargetFN), '.md');
    if File.Exists(lMarkdown) then
      File.Delete(lMarkdown);
    Files.Remove(aFile.RelativeFN.Replace('\', '/'));
  end;
end;

method Project.ExpandFiles(s: String): sequence of String;
begin
  if (s = nil) then begin
    yield s;
    exit;
  end;
  if not s.Contains('*') then begin
    var lKey := s.Replace('\', '/');
    if lKey.StartsWith('/') then
      lKey := lKey.Substring(1);

    if fFiles.ContainsKey(lKey) then begin
      yield lKey;
      exit;
    end;

    var lFolderIndex := lKey.TrimEnd('/')+'/index.md';
    if fFiles.ContainsKey(lFolderIndex) then begin
      yield lFolderIndex;
      exit;
    end;

    if not lKey.EndsWith('.md') then begin
      var lMarkdownFile := lKey+'.md';
      if fFiles.ContainsKey(lMarkdownFile) then begin
        yield lMarkdownFile;
        exit;
      end;
    end;

    yield s;
    exit;
  end;
  for each el in fFiles.Keys do begin
    if MatchString(s, el) then
      yield el;
  end;
end;

method Project.EffectiveFullFN(aFile: ProjectFile): String;
begin
  if not String.IsNullOrEmpty(aFile.SourceFullFN) then
    exit aFile.SourceFullFN;

  exit aFile.FullFN;
end;

method Project.ResolveRelativeURL(aBaseRelativeFN, aURL: String): String;
begin
  result := aURL;
  if not result.StartsWith('/') then begin
    var lBase := aBaseRelativeFN.Replace('\', '/');
    if lBase.EndsWith('/') then
      result := lBase+result
    else
      result := lBase.Substring(0, lBase.LastIndexOf('/')+1)+result;
  end;
  result := Context.ResolvePath(result);
end;

method Project.ResolveMountedStaticFile(aURL: String): String;
begin
  if String.IsNullOrEmpty(fContext.CurrentFile:MountedFrom) then
    exit;

  if aURL.StartsWith('/') then
    exit;

  result := ResolveRelativeURL(fContext.CurrentFile.MountedFrom, aURL);
  result := result.TrimStart('/');
  if not OtherFilesDict.Contains(result) then
    result := nil;
end;

method Project.ResolveIncludedStaticFile(aTemplateRelativeFN, aURL: String): String;
begin
  if String.IsNullOrEmpty(aURL) or aURL.StartsWith('/') then
    exit;

  result := ResolveRelativeURL(fContext.CurrentFile.RelativeFN, aURL).TrimStart('/');
  if OtherFilesDict.Contains(result) then
    exit;

  result := ResolveRelativeURL(aTemplateRelativeFN, aURL).TrimStart('/');
  if OtherFilesDict.Contains(result) then
    exit;

  result := nil;
end;

method Project.MakeCurrentRelativeURL(aTargetSitePath: String): String;
begin
  result := aTargetSitePath.Replace('\', '/');
  if not result.StartsWith('/') then
    result := '/'+result;

  var lCurrent := fContext.CurrentFile.TargetURL.Replace('\', '/');
  if lCurrent.StartsWith('/') then
    lCurrent := lCurrent.Substring(1);
  if result.StartsWith('/') then
    result := result.Substring(1);

  var lCurrentDir := if lCurrent.EndsWith('/') then lCurrent else lCurrent.Substring(0, lCurrent.LastIndexOf('/')+1);
  var lCurrentParts := lCurrentDir.Split(['/'], StringSplitOptions.RemoveEmptyEntries);
  var lTargetParts := result.Split(['/'], StringSplitOptions.RemoveEmptyEntries);
  var lCommon := 0;
  while (lCommon < lCurrentParts.Length) and (lCommon < lTargetParts.Length) and (lCurrentParts[lCommon] = lTargetParts[lCommon]) do
    inc(lCommon);

  var lItems := new List<String>;
  for i: Integer := lCommon to lCurrentParts.Length-1 do
    lItems.Add('..');
  for i: Integer := lCommon to lTargetParts.Length-1 do
    lItems.Add(lTargetParts[i]);

  if lItems.Count = 0 then
    exit '.';
  exit String.Join('/', lItems);
end;

method Project.NavigationChildBase(aFile: ProjectFile): String;
begin
  var lRelative := aFile.RelativeFN.Replace('\', '/');
  if lRelative.EndsWith('/index.md') or (lRelative = 'index.md') then
    exit Path.GetDirectoryName(aFile.RelativeFN).Replace('\', '/');

  exit Path.Combine(Path.GetDirectoryName(aFile.RelativeFN), Path.GetFileNameWithoutExtension(aFile.RelativeFN)).Replace('\', '/');
end;

method Project.TryResolveProjectFileURL(aPath: String; out aURL: String): Boolean;
begin
  result := false;
  aURL := aPath;

  var p: ProjectFile;
  var lKey := if aPath.StartsWith('/') then aPath.Substring(1) else aPath;

  if fFiles.TryGetValue(lKey, out p) then begin
    aURL := p.TargetURL;
    exit true;
  end;

  if fFiles.TryGetValue((aPath.TrimEnd('/')+'/index.md').TrimStart('/'), out p) then begin
    aURL := p.TargetURL;
    exit true;
  end;

  if fFiles.TryGetValue(lKey.TrimEnd('/')+'.md', out p) then begin
    aURL := p.TargetURL;
    exit true;
  end;

  var lTarget := aPath;
  if not lTarget.EndsWith('/') then
    lTarget := lTarget+'/';
  if fFiles.Any(ar -> ar.Value.TargetURL = lTarget) then begin
    aURL := lTarget;
    exit true;
  end;
end;

method Project.ResolveSitePath(aParentFile: ProjectFile; aPath: String): String;
begin
  result := aPath;
  if String.IsNullOrEmpty(result) then
    exit;

  if not result.StartsWith('/') then
    result := Path.Combine(Path.GetDirectoryName(aParentFile.RelativeFN), result);

  result := Context.ResolvePath(result.Replace('\', '/')).TrimStart('/');
end;

method Project.ResolveMountSource(aFile: ProjectFile; aPath: String): String;
begin
  if (length(aFile.MountedFrom) > 0) and not aPath.StartsWith('/') then
    exit ResolveRelativeURL(aFile.MountedFrom, aPath).TrimStart('/');
  result := ResolveSitePath(aFile, aPath);
end;

method Project.MountedRelativeFN(aParentFile: ProjectFile; aSourceRelativeFN, aMountTarget: String): String;
begin
  if not String.IsNullOrEmpty(aMountTarget) then
    exit ResolveSitePath(aParentFile, aMountTarget);

  exit Path.Combine(NavigationChildBase(aParentFile), Path.GetFileName(aSourceRelativeFN)).Replace('\', '/');
end;

method Project.MaterializeMountedFile(aSourceRelativeFN, aTargetRelativeFN: String; aFromFile: ProjectFile; aFlags: HashSet<String>): ProjectFile;
begin
  var lSourceKey := aSourceRelativeFN.TrimStart('/');
  var lTargetKey := aTargetRelativeFN.TrimStart('/');
  var lSourceFile: ProjectFile;
  if not fFiles.TryGetValue(lSourceKey, out lSourceFile) then begin
    fLogger.Warn('Cannot mount '+aSourceRelativeFN+' referenced from '+aFromFile.RelativeFN);
    exit;
  end;

  var lExisting: ProjectFile;
  if fFiles.TryGetValue(lTargetKey, out lExisting) then begin
    if lExisting.FullFN = lSourceFile.FullFN then begin
      fVisitedMounts.Add(lTargetKey);
      lExisting.NavigationFlags.Clear;
      lExisting.NavigationFlags.UnionWith(coalesce(aFlags, aFromFile.NavigationFlags));
      exit lExisting;
    end;

    fLogger.Error('Cannot mount '+aSourceRelativeFN+' as '+lTargetKey+' because that path already exists.');
    exit;
  end;

  result := new ProjectFile(
    FullFN := lSourceFile.FullFN,
    SourceFullFN := EffectiveFullFN(lSourceFile),
    MountedFrom := if length(lSourceFile.MountedFrom) > 0 then lSourceFile.MountedFrom else lSourceFile.RelativeFN,
    IncludeFile := lSourceFile.IncludeFile,
    Touched := true,
    Format := lSourceFile.Format,
    RelativeFN := lTargetKey);
  result.NavigationFlags.UnionWith(coalesce(aFlags, aFromFile.NavigationFlags));
  fVisitedMounts.Add(lTargetKey);
  fFiles.Add(lTargetKey, result);
  LoadFileHeader(result);
end;

method Project.MaterializeMountedFolder(aSourceRelativeFolder, aTargetRelativeFolder: String; aFromFile: ProjectFile; aFlags: HashSet<String>): ProjectFile;
begin
  var lSourceFolder := aSourceRelativeFolder.TrimStart('/').TrimEnd('/')+'/';
  var lTargetFolder := aTargetRelativeFolder.TrimStart('/').TrimEnd('/')+'/';

  for each lSourceFile in fFiles.Values.Where(f -> f.RelativeFN.Replace('\', '/').StartsWith(lSourceFolder)).ToList do begin
    var lSourceRelative := lSourceFile.RelativeFN.Replace('\', '/');
    var lTargetRelative := lTargetFolder+lSourceRelative.Substring(lSourceFolder.Length);
    MaterializeMountedFile(lSourceRelative, lTargetRelative, aFromFile, aFlags);
  end;

  var lIndex := lTargetFolder+'index.md';
  if not fFiles.TryGetValue(lIndex, out result) then
    fLogger.Warn('Mounted folder '+aSourceRelativeFolder+' referenced from '+aFromFile.RelativeFN+' has no index.md');
end;

method Project.BuildMountedNavigation(aParent: TocEntry; aFile: ProjectFile; aMount: String; aFlags: HashSet<String>);
begin
  var lMount := aMount.Trim;
  var lTarget: String := nil;
  var lAs := lMount.IndexOf(' as ', StringComparison.InvariantCultureIgnoreCase);
  if lAs >= 0 then begin
    lTarget := lMount.Substring(lAs+4).Trim;
    lMount := lMount.Substring(0, lAs).Trim;
  end;

  var lSource := ResolveMountSource(aFile, lMount);
  var lMountedFile: ProjectFile := nil;
  if lSource.EndsWith('/') or fFiles.ContainsKey(lSource.TrimEnd('/')+'/index.md') then begin
    var lTargetFolder := if not String.IsNullOrEmpty(lTarget) then MountedRelativeFN(aFile, lSource.TrimEnd('/'), lTarget) else Path.Combine(NavigationChildBase(aFile), Path.GetFileName(lSource.TrimEnd('/'))).Replace('\', '/');
    lMountedFile := MaterializeMountedFolder(lSource, lTargetFolder, aFile, aFlags);
  end
  else begin
    var lTargetFile := MountedRelativeFN(aFile, lSource, lTarget);
    lMountedFile := MaterializeMountedFile(lSource, lTargetFile, aFile, aFlags);
  end;

  if lMountedFile = nil then
    exit;

  fSelectedNavigation.Add(lMountedFile.RelativeFN.Replace('\', '/'));
  var r := new TocEntry(aParent, fContext, lMountedFile);
  if aParent = nil then
    fContext.nav.Add(r)
  else
    aParent.children.Add(r);
  lMountedFile.Toc := r;
  BuildNavigation(r, lMountedFile);
end;

method Project.BuildNavigationEntry(aParent: TocEntry; aFile: ProjectFile; aIndex: String; aHidden: Boolean);
begin
  var lIndex := aIndex;
  var lTitle: String := nil;
  var lAnch: String := nil;
  if lIndex.Contains(' ') then begin
    lTitle := lIndex.Substring(lIndex.IndexOf(' ')+1).Trim;
    if lTitle = '' then
      lTitle := nil;
    lIndex := lIndex.Substring(0, lIndex.IndexOf(' '));
  end;
  if lIndex.Contains('#') then begin
    lAnch := lIndex.Substring(lIndex.IndexOf('#')).Trim;
    lIndex := lIndex.Substring(0, lIndex.IndexOf('#'));
  end;
  var lTargetBase := Path.GetDirectoryName(aFile.RelativeFN).Replace('\', '/');
  var lTargets := ExpandFiles(ResolveSitePath(aFile, lIndex)).ToList;
  if not String.IsNullOrEmpty(aFile.MountedFrom) then begin
    var lSourceBase := Path.GetDirectoryName(aFile.MountedFrom).Replace('\', '/');
    for each lSource in ExpandFiles(Path.Combine(lSourceBase, lIndex).Replace('\', '/')) do begin
      var lSourceKey := lSource.TrimStart('/');
      var lTargetKey := if lSourceKey.StartsWith(lSourceBase+'/') then Path.Combine(lTargetBase, lSourceKey.Substring(lSourceBase.Length+1)).Replace('\', '/') else Path.Combine(lTargetBase, Path.GetFileName(lSourceKey)).Replace('\', '/');
      MaterializeMountedFile(lSourceKey, lTargetKey, aFile);
      if lSourceKey ≠ lTargetKey then
        lTargets.Remove(lSourceKey);
      if not lTargets.Contains(lTargetKey) then
        lTargets.Add(lTargetKey);
    end;
  end;
  for each tar in lTargets.OrderBy(f -> Path.GetFileName(f).ToLowerInvariant) do begin
    var pf: ProjectFile;
    if not fFiles.TryGetValue(if tar.StartsWith('/') then tar.Substring(1) else tar, out pf) then begin
      fLogger.Warn('Cannot open nav info for '+tar+' referenced from '+aFile.RelativeFN);
      continue;
    end;
    if aHidden and (pf.reviewstatus <> 'hidden') then
      pf.Properties['status'] := 'hidden:'+if not String.IsNullOrEmpty(pf.reviewstatus) then pf.reviewstatus+':'+pf.reviewparameter else '';
    fSelectedNavigation.Add(pf.RelativeFN.Replace('\', '/'));
    if length(pf.MountedFrom) = 0 then begin
      pf.NavigationFlags.Clear;
      pf.NavigationFlags.UnionWith(aFile.NavigationFlags);
    end;
    var r := new TocEntry(aParent, fContext, pf);
    if not String.IsNullOrEmpty(lTitle) then
      r.title := lTitle;
    if aParent = nil then
      fContext.nav.Add(r)
    else
      aParent.children.Add(r);
    if lAnch = nil then begin
      pf.Toc := r;
      BuildNavigation(r, pf);
    end
    else
      r.anchor := lAnch;
  end;
end;

method Project.BuildNavigation(aParent: TocEntry; aFile: ProjectFile);
begin
  if fNavGuard.Contains(aFile.RelativeFN) then begin
    fLogger.Error('Navigation recursively calls itself in: '+aFile.RelativeFN);
    var lPar := aParent;
    while lPar <> nil do begin
      fLogger.Warn('Call Stack: '+lPar.File:RelativeFN);
      lPar := lPar.Parent;
    end;
    exit;
  end;
  fNavGuard.Add(aFile.RelativeFN);
  for each index in aFile.Properties.GetValues('index') do begin
    var lSpec: NavigationSpec;
    try
      lSpec := NavigationSpec.Parse(index);
    except
      on e: ArgumentException do begin
        fLogger.Error(aFile.RelativeFN+': '+e.Message);
        raise;
      end;
    end;
    if not lSpec.Matches(aFile.NavigationFlags) then begin
      ExcludeNavigation(aFile, lSpec.Text);
      continue;
    end;
    var lIndex := lSpec.Text;
    var hidden := false;
    if lIndex.StartsWith('!') then begin
      if not edit then
        continue;
      lIndex := lIndex.Substring(1);
      hidden := true;
    end;
    if lIndex = '-' then begin
      if (aParent <> nil) and (aParent.children.Count > 0) then begin
        aParent.children.Last.seperatorafter := true;
      end;
      continue;
    end;
    if lIndex.StartsWith('@mount ') then begin
      var lFlags := new HashSet<String>(aFile.NavigationFlags, StringComparer.OrdinalIgnoreCase);
      lFlags.UnionWith(lSpec.AddedFlags);
      BuildMountedNavigation(aParent, aFile, lIndex.Substring(7), lFlags);
    end
    else begin
      BuildNavigationEntry(aParent, aFile, lIndex, hidden);
    end;
  end;
  if (aFile.Properties['sort_by'] = 'title') and (aParent <> nil) then begin
    aParent.children.Sort((a, b) -> a.title.CompareTo(b.title));
  end;
  // Only ancestors are recursive; another navigation branch may reuse this page.
  fNavGuard.Remove(aFile.RelativeFN);
end;

method Project.CopyFile(a: String; b: String; aAlways: Boolean := false);
begin
  var sp := Path.GetDirectoryName(b);
  if not Directory.Exists(sp) then
    Directory.CreateDirectory(sp);
  if not aAlways and File.Exists(b) then begin
    if File.GetLastWriteTimeUtc(a) <= File.GetLastWriteTimeUtc(b) then
      exit;
  end;
  fLogger.Debug('Copying '+a);
  File.Copy(a, b, true);
end;

method Project.EmbeddedThemeResourceName(aResource: String): String;
begin
  exit 'themes/'+fBuiltinTheme+'/'+aResource.Replace('\', '/');
end;

method Project.OpenThemeResource(aResource: String): Stream;
begin
  if length(fBuiltinTheme) > 0 then
    exit typeOf(Project).Assembly.GetManifestResourceStream(EmbeddedThemeResourceName(aResource));
  exit File.OpenRead(Path.Combine(ThemePath, aResource));
end;

method Project.CopyThemeResource(aResource, aOutputFile: String);
begin
  if length(fBuiltinTheme) = 0 then begin
    CopyFile(Path.Combine(ThemePath, aResource), aOutputFile);
    exit;
  end;

  var sp := Path.GetDirectoryName(aOutputFile);
  if not Directory.Exists(sp) then
    Directory.CreateDirectory(sp);
  using lInput := OpenThemeResource(aResource) do begin
    if not assigned(lInput) then begin
      fLogger.Error('Embedded theme resource not found: '+EmbeddedThemeResourceName(aResource));
      exit;
    end;
    using lOutput := File.Create(aOutputFile) do
      lInput.CopyTo(lOutput);
  end;
end;

method Project.GenerateFile(aFile: ProjectFile);
begin
  if aFile.IncludeFile then
    exit;
  var s := '/'+aFile.RelativeFN.Replace('\', '/');
  if s.EndsWith('index.md') then
    s := s.Substring(0, s.Length-8)
  else if s.EndsWith('.md') then
    s := s.Substring(0, s.Length-3)+'/';
  fUnknownTargets.Remove(aFile.RelativeFN);
  fHrefs.Remove(aFile.RelativeFN);
  fKnownHrefs.Remove(s);
  fContext.CurrentFile := aFile;
  aFile.IncludeDates.Clear;
  aFile.BuildDate := System.IO.File.GetLastWriteTimeUtc(EffectiveFullFN(aFile));
  case aFile.Format of
    FileFormat.Markdown: begin

        fLogger.Debug('Processing '+aFile.RelativeFN);
        var cp := new DotLiquid.RenderParameters;
        cp.Registers := new DotLiquid.Hash;
        cp.Registers.Add('__project', self);

        cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
        cp.Registers["file_system"] := self;
        fHeadings.Clear;
        var lResolved := DotLiquid.Template.Parse(aFile.Content).Render(cp);
        var lWork := RenderMarkdown(lResolved);
        lWork := AdjustHtmlImageURLs(lWork);

        // Preserve numeric bookmarks previously published on these pages.
        var lBookmarkHeading := case aFile.RelativeFN.Replace(#92, '/') of
          'API/StandardTypes/Char.md': 'literals';
          'Oxygene/Types/ClassReferences.md': 'virtual-constructors-and-status-members';
          'Platforms/Cocoa/FX.md': 'supported-sdks';
          'Platforms/Cocoa/PointerReferences.md': 'plain-object-references';
        else
          nil;
        end;
        if assigned(lBookmarkHeading) then
          lWork := lWork.Replace('<h2 id="'+lBookmarkHeading+'">', '<h2 id="1"><span id="'+lBookmarkHeading+'"></span>');

        var lHrefs := new HashSet<String>;
        for each m: System.Text.RegularExpressions.Match in System.Text.RegularExpressions.Regex.Matches(
          lWork, '<[a-z][^<>]*?\s(?:id|name)=(?:"([^"]+)"|''([^'']+)'')', System.Text.RegularExpressions.RegexOptions.IgnoreCase) do
          lHrefs.Add(System.Net.WebUtility.HtmlDecode(if m.Groups[1].Success then m.Groups[1].Value else m.Groups[2].Value));
        fKnownHrefs[s] := lHrefs;

        for each m: System.Text.RegularExpressions.Match in System.Text.RegularExpressions.Regex.Matches(
          lWork, '<(h[1-6]) id="([^"]+)">(.*?)</\1>', System.Text.RegularExpressions.RegexOptions.Singleline) do
          fHeadings.Add(Tuple.Create(m.Groups[1].Value, m.Groups[2].Value, m.Groups[3].Value));

        if String.IsNullOrEmpty(aFile.Title) then
          fLogger.Error(aFile.RelativeFN+' does not have a title!');
        var lTitle := aFile.Properties.Get('unique_title');
        if String.IsNullOrEmpty(lTitle) then begin
          lTitle := aFile.Properties.Get('page_title');
          if String.IsNullOrEmpty(lTitle) then
            lTitle := aFile.Title;
          if not String.IsNullOrEmpty(aFile.Properties.Get('unique_title_suffix')) then
            lTitle := lTitle+' '+aFile.Properties.Get('unique_title_suffix').TrimStart;
        end;
        for each elv in coalesce(aFile.Properties.Get('keywords'), '').Split([';', ','], StringSplitOptions.RemoveEmptyEntries) do
          fHeadings.Add(Tuple.Create('', '', elv));
        fIndexer:&Index(aFile.TargetURL, lTitle, String.Join(#13#10, fHeadings.Select(a -> a[2])), lWork);

        if aFile.Properties['toc']:Trim:ToLowerInvariant = 'true' then begin
          lWork := GenerateToc+lWork;
        end;

        var lTarget := Path.Combine(fPath, Output, aFile.TargetFN);
        if not Directory.Exists(Path.GetDirectoryName(lTarget)) then
          Directory.CreateDirectory(Path.GetDirectoryName(lTarget));
        fLogger.Debug('Processing '+aFile.RelativeFN);
        if not aFile.Hidden then
          File.WriteAllText(Path.ChangeExtension(lTarget, '.md'),
            '# '+StripHtml(coalesceEmpty(aFile.Properties['page_title'], aFile.Title, aFile.RelativeFN.Replace('\', '/')))+#10+#10+PageMarkdown(lResolved))
        else
          File.Delete(Path.ChangeExtension(lTarget, '.md'));
        using fs := new StreamWriter(lTarget) do
          ProcessContent(fs, lWork);
      end;
    else
      fLogger.Error('Unknown format');
  end;
end;

method Project.ProcessContent(fs: StreamWriter; aInput: String);
begin
  var rp := new DotLiquid.RenderParameters();
  fContext.content := aInput;
  rp.Registers := new DotLiquid.Hash;
  rp.Registers.Add('__project', self);

  rp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  rp.Registers["file_system"] := self;

  var lHomepage: ProjectFile;
  if OtherFilesDict.Contains('llms.txt') or (Files.TryGetValue('index.md', out lHomepage) and not lHomepage.Hidden) then
    rp.LocalVariables['llms_url'] := fContext.MakeRelative('/llms.txt');
  rp.LocalVariables['markdown_url'] := if fContext.CurrentFile.Hidden then nil else 'index.md';
  BaseTemplate.Render(fs, rp);
end;

method Project.ReadTemplateFile(acontext: DotLiquid.Context; templateName: String): String;
begin
  templateName := templateName.Trim(['"']);
  if not ThemeFiles.TryGetValue(templateName, out result) then begin
    var lPath := fContext.MakeAbsolute(templateName);
    //fLogger.Debug('Triggered include: '+lPath+' from '+fContext.CurrentFile.RelativeFN);
    exit AdjustIncludedHtmlImageURLs(GetCachedTemplateFile(lPath), lPath);
  end;
end;

class constructor Project;
begin
  DotLiquid.Template.RegisterTag<Todo>('todo');
  DotLiquid.Template.RegisterTag<ChildPages>('child_pages');
  DotLiquid.Template.RegisterTag<Lightbox>('lightbox');
  DotLiquid.Template.RegisterTag<Resolve>('resolve');
  DotLiquid.Template.RegisterFilter(typeOf(MyFilters));
end;

method Project.MarkdownDestination(aURL: String): String;
begin
  result := aURL;
  if (length(aURL) = 0) or aURL.StartsWith('#') or aURL.StartsWith('?') or aURL.StartsWith('//') then
    exit;
  var lPath := aURL;
  var lSuffix := '';
  var i := lPath.IndexOfAny(['?', '#']);
  if i >= 0 then begin
    lSuffix := lPath.Substring(i);
    lPath := lPath.Substring(0, i);
  end;
  if System.Text.RegularExpressions.Regex.IsMatch(lPath, '^[a-zA-Z][a-zA-Z0-9+.-]*:') then begin
    var lBase := Settings.Get('markdown-base-url'):TrimEnd('/');
    if (length(lBase) = 0) or not lPath.StartsWith(lBase+'/', StringComparison.OrdinalIgnoreCase) then
      exit;
    lPath := lPath.Substring(lBase.Length);
  end;

  var lSource := fContext.CurrentFile.RelativeFN;
  var lPublic := fContext.CurrentFile.TargetFN;
  // Author links are relative to the source file. Liquid can also emit
  // paths relative to the published directory, one level deeper for leaf pages.
  for each lBaseFile in [lSource, lPublic] do begin
    var lKey := ResolveRelativeURL('/'+lBaseFile.Replace('\', '/').TrimStart('/'), Uri.UnescapeDataString(lPath)).TrimStart('/');
    if OtherFilesDict.Contains(lKey) then
      exit String.Join('/', MakeCurrentRelativeURL(lKey).Split('/').Select(segment -> Uri.EscapeDataString(segment)))+lSuffix;
    if lKey.EndsWith('/index.html') or (lKey = 'index.html') then
      lKey := lKey.Substring(0, lKey.Length-10);
    var lStem := lKey.TrimEnd('/');
    var lIndex := (lStem+'/index.md').TrimStart('/');
    for each lCandidate in [lKey, lIndex, lStem+'.md'] do begin
      var lPage: ProjectFile;
      if fFiles.TryGetValue(lCandidate, out lPage) and not lPage.IncludeFile and not lPage.Hidden then
        exit String.Join('/', MakeCurrentRelativeURL(Path.ChangeExtension(lPage.TargetFN, '.md')).Split('/').Select(segment -> Uri.EscapeDataString(segment)))+lSuffix;
    end;
  end;
end;

method Project.PageMarkdown(aResolved: String): String;
begin
  // Match literal regions first. Only the destination capture is replaced, so
  // labels, reference names, titles, whitespace and surrounding HTML survive.
  result := MarkdownTokens.Replace(aResolved, m -> begin
    var lURL := m.Groups['url'];
    if not lURL.Success then
      exit m.Value;
    var i := lURL.Index-m.Index;
    exit m.Value.Substring(0,i)+MarkdownDestination(lURL.Value)+m.Value.Substring(i+lURL.Length);
  end);
end;

method Project.AdjustURL(s: String): String;
begin
  if s.StartsWith('http:') or s.StartsWith('https:') or (s.StartsWith('#')) then
    exit s;

  var anch := '';
  var a := s.LastIndexOf('#');
  if a <> -1 then begin
    anch := s.Substring(a);
    s := s.Substring(0, a);
  end;
  var lOriginalURL := s;
  s := ResolveRelativeURL(fContext.CurrentFile.RelativeFN, s); // process `.` and `..` inside path. case = `/path1/path2/./path3/../path4`
  if OtherFilesDict.Contains(if s.StartsWith('/') then s.Substring(1) else s) then begin
    exit fContext.MakeRelative((if not s.StartsWith('/') then '/' else '')+s);
  end;

  var lMountedStaticFile := ResolveMountedStaticFile(lOriginalURL);
  if not String.IsNullOrEmpty(lMountedStaticFile) then
    exit fContext.MakeRelative('/'+lMountedStaticFile);

  if not TryResolveProjectFileURL(s, out s) then begin
    var lResolved := false;
    if not lOriginalURL.StartsWith('/') then begin
      var lChildRelativeURL := ResolveRelativeURL(NavigationChildBase(fContext.CurrentFile)+'/index.md', lOriginalURL);
      lResolved := TryResolveProjectFileURL(lChildRelativeURL, out s);
    end;
    if not lResolved then begin
      if not s.EndsWith('/') then
        s := s+'/';
      AppendUnknownTarget(s, fContext.CurrentFile.RelativeFN);
      fLogger.Warn(fContext.CurrentFile.RelativeFN+': refers to unknown target: '+s);
      exit '';
    end;
  end;
  if anch <> '' then begin
    if s.EndsWith('index.html') then
      AddHRef(s.Substring(0, s.Length-10)+anch, fContext.CurrentFile.RelativeFN)
    else
      AddHRef(s+'/'+anch, fContext.CurrentFile.RelativeFN);
  end;
  s := fContext.MakeRelative(coalesce(s, ''));
  exit s+anch;
end;

method Project.AdjustHtmlImageURLs(aInput: String): String;
begin
  exit System.Text.RegularExpressions.Regex.Replace(aInput, '(<img\b[^>]*?\bsrc\s*=\s*)(["''])(.*?)(\2)', m -> begin
    var lURL := m.Groups[3].Value;
    if lURL.StartsWith('/') or lURL.StartsWith('../') or lURL.StartsWith('http:') or lURL.StartsWith('https:') or lURL.StartsWith('data:') or lURL.StartsWith('#') then
      exit m.Value;

    var lAdjusted := AdjustURL(lURL);
    if String.IsNullOrEmpty(lAdjusted) then
      exit m.Value;

    exit m.Groups[1].Value+m.Groups[2].Value+lAdjusted+m.Groups[4].Value;
  end, System.Text.RegularExpressions.RegexOptions.IgnoreCase);
end;

method Project.AdjustIncludedHtmlImageURLs(aInput, aTemplateRelativeFN: String): String;
begin
  exit System.Text.RegularExpressions.Regex.Replace(aInput, '(<img\b[^>]*?\bsrc\s*=\s*)(["''])(.*?)(\2)', m -> begin
    var lURL := m.Groups[3].Value;
    if lURL.StartsWith('/') or lURL.StartsWith('../') or lURL.StartsWith('http:') or lURL.StartsWith('https:') or lURL.StartsWith('data:') or lURL.StartsWith('#') then
      exit m.Value;

    var lStaticFile := ResolveIncludedStaticFile(aTemplateRelativeFN, lURL);
    if String.IsNullOrEmpty(lStaticFile) then
      exit m.Value;

    exit m.Groups[1].Value+m.Groups[2].Value+MakeCurrentRelativeURL('/'+lStaticFile)+m.Groups[4].Value;
  end, System.Text.RegularExpressions.RegexOptions.IgnoreCase);
end;

method Project.RenderMarkdown(aSource: String): String;
begin
  var lOptions := new RemObjects.Elements.RTL.Markdown.MarkdownOptions;
  lOptions.AllowRawHtml := true;
  lOptions.UseLegacyHeadingIds := true;
  lOptions.RewriteUrl := aUrl ->
    if aUrl.StartsWith('mailto:', true) then aUrl else AdjustURL(aUrl);
  result := RemObjects.Elements.RTL.Markdown.Markdown.ToHtml(aSource, lOptions);
  result := System.Text.RegularExpressions.Regex.Replace(result, '<a href="(?=https?://)',
    '<a class="foreignlink" href="', System.Text.RegularExpressions.RegexOptions.IgnoreCase);
  result := System.Text.RegularExpressions.Regex.Replace(result, '<a href="">(.*?)</a>',
    '<span class="brokenlink">$1</span>', System.Text.RegularExpressions.RegexOptions.Singleline);
end;

class method Project.GetHeadingLevel(s: String): Integer;
begin
  exit case s of
    'h1': 1;
    'h2': 2;
    'h3': 3;
    'h4': 4;
    'h5': 5;
    'h6': 5;
  else
    1;
  end;
end;

method Project.AddToToc(aHeadingLevel: Integer; var aIndex: Integer; aTarget: FileTocNode; aMax: Integer);
begin
  if aIndex < fHeadings.Count then begin
    loop begin
      var lItemLevel := GetHeadingLevel(fHeadings[aIndex].Item1);
      if lItemLevel > aMax then begin
        inc(aIndex);
        if (aIndex >= fHeadings.Count) then
          break;
        continue;
      end;
      if lItemLevel < aHeadingLevel then
        exit;

      var lNewItem := new FileTocNode();
      lNewItem.ID := fHeadings[aIndex].Item2;
      lNewItem.Value := fHeadings[aIndex].Item3;
      aTarget.Items.Add(lNewItem);
      inc(aIndex);
      if (aIndex >= fHeadings.Count) then
        break;
      var lSubLevel := GetHeadingLevel(fHeadings[aIndex].Item1);
      if lSubLevel > lItemLevel then begin
        AddToToc(lSubLevel, var aIndex, lNewItem, aMax);
        if (aIndex >= fHeadings.Count) then
          break;
      end;
    end;
  end;
end;

method Project.GenerateToc: String;
begin
  if fHeadings.Count = 0 then
    exit;

  var lRoot := new FileTocNode;
  var i: Integer := 0;
  var lMaxTocLevel: Integer;
  if not Int32.TryParse(coalesce(fContext.CurrentFile.Properties['tocmaxlevel'], ''), out lMaxTocLevel) then
    lMaxTocLevel := 6;
  while i < fHeadings.Count-1 do begin
    AddToToc(GetHeadingLevel(fHeadings[i].Item1), var i, lRoot, lMaxTocLevel);

  end;
  var sb := new StringBuilder;
  sb.Append('<div class="doctoc"><h2>Table of contents</h2>');
  WriteToc(sb, lRoot);
  sb.Append('</div>');
  exit sb.ToString;
end;

method Project.WriteToc(sb: StringBuilder; atoc: FileTocNode);
begin
  if atoc.Items.Count = 0 then
    exit;
  sb.Append('<ul>');
  for i: Integer := 0 to atoc.Items.Count-1 do begin
    sb.AppendFormat('<li><a href="#{0}">', atoc.Items[i].ID);
    sb.Append(System.Net.WebUtility.HtmlEncode(System.Net.WebUtility.HtmlDecode(StripHtml(atoc.Items[i].Value))));
    sb.Append('</a>');
    WriteToc(sb, atoc.Items[i]);
    sb.Append('</li>')
  end;
  sb.Append('</ul>');
end;

class method Project.StripHtml(s: String): String;
begin
  var sb := new StringBuilder(s.Length);

  var i := 0;
  while i < s.Length do begin
    if s[i] = '<' then begin
      while (i < s.Length) and (s[i] <> '>') do
        inc(i);
    end
    else
      sb.Append(s[i]);
    inc(i);
  end;
  exit sb.ToString;
end;

method Project.GetCachedTemplateFile(s: String): String;
begin
  var x: Tuple<DateTime, String>;
  if s.StartsWith('/') then
    s := s.Substring(1);
  var lRealPath := Path.GetFullPath(Path.Combine(fPath, s.Replace('/', Path.DirectorySeparatorChar)));
  var fd := if File.Exists(lRealPath) then File.GetLastWriteTimeUtc(lRealPath) else DateTime.MinValue;
  fContext.CurrentFile.IncludeDates[lRealPath] := fd;
  if fTemplateFiles.TryGetValue(s, out x) then begin
    if x.Item1 = fd then begin
      if fd = DateTime.MinValue then begin
        fLogger.Error('Include file not found: '+s+' referenced from '+fContext.CurrentFile.RelativeFN);
        exit '';
      end;
      exit x.Item2;
    end;
  end;
  if File.Exists(lRealPath) then begin
    result := File.ReadAllText(lRealPath);
    if result.StartsWith('---') then begin
      var n := result.IndexOf('---', 5);
      if n <> -1 then begin
        result := result.Substring(n+3).TrimStart;
      end;
    end;
    fTemplateFiles[s] := (fd, result);
    exit;
  end;
  fTemplateFiles[s] := (fd, '');
  fLogger.Error('Include file not found: '+s+' referenced from '+fContext.CurrentFile.RelativeFN);
  exit '';
end;

method Project.Refresh;
begin
  locking self do begin
    var lSettings := Path.Combine(fPath, '_config');
    if not File.Exists(lSettings) then
      lSettings := Path.Combine(fPath, '_config.json');
    ReadSettings(lSettings, fOverrides);

    LoadTheme;

    var lPath := fPath;
    if not lPath.EndsWith(Path.DirectorySeparatorChar) then
      lPath := lPath+Path.DirectorySeparatorChar;
    for each el in fFiles do
      el.Value.Touched := false;

    OtherFiles.Clear;
    OtherFilesDict.Clear;

    FindFiles(lPath, lPath);
    for each el in fFiles.Where(a -> not a.Value.Touched and ((length(a.Value.MountedFrom) = 0) or not File.Exists(EffectiveFullFN(a.Value)))).ToList do begin
      var lOutput := Path.Combine(fPath, Output, el.Value.TargetFN);
      if File.Exists(Path.ChangeExtension(lOutput, '.md')) then
        File.Delete(Path.ChangeExtension(lOutput, '.md'));
      if length(el.Value.MountedFrom) > 0 then begin
        if File.Exists(lOutput) then
          File.Delete(lOutput);
      end;
      fFiles.Remove(el.Key);
    end;

    for each el in fFiles.ToList do begin
      var date := File.GetLastWriteTimeUtc(EffectiveFullFN(el.Value));
      fLogger.Debug('Checking '+el.Value.FullFN+' filedate: '+date+' loaddate:'+el.Value.LoadDate);
      if date > el.Value.LoadDate then begin
        LoadFileHeader(el.Value);
        FileUpdated:Invoke(el.Value.RelativeFN, el.Value.TargetURL);
      end;
    end;
    BuildNavRoot;
    for each lFile in fFiles.Values do
      InvalidateIncludedFiles(lFile);
  end;
end;

method Project.BeginRefresh;
begin
  if interlockedExchange(var fBeforeRefresh, 1) = 1 then
    exit;
  async begin
    interlockedExchange(var fBeforeRefresh, 0);
    Refresh;
  end;
end;

method Project.BuildNavRoot;
begin
  fContext.nav.Clear;
  fNavGuard.Clear;
  fVisitedMounts.Clear;
  fExcludedMountedPages.Clear;
  fSelectedNavigation.Clear;
  for each lFile in fFiles.Values do
    lFile.Toc := nil;

  if not fFiles.ContainsKey('index.md') then
    raise new ArgumentException('index.md file missing');

  var lVal := fFiles['index.md'];
  var lEntry := new TocEntry(nil, fContext, lVal);
  lVal.Toc := lEntry;
  fContext.nav.Add(lEntry);
  BuildNavigation(lEntry, lVal);

  // Standalone source pages use the same child selection as their mounted copies.
  for each lFile in fFiles.Values.ToList do begin
    if not assigned(lFile.Toc) and lFile.Content:Contains('{% child_pages') then begin
      var lDetached := new TocEntry(nil, fContext, lFile);
      lFile.Toc := lDetached;
      BuildNavigation(lDetached, lFile);
    end;
  end;
  for each lPair in fFiles.ToList do begin
    var lFile := lPair.Value;
    if length(lFile.MountedFrom) = 0 then
      continue;
    if not fVisitedMounts.Contains(lPair.Key) or
      (fExcludedMountedPages.Contains(lPair.Key) and not fSelectedNavigation.Contains(lPair.Key)) then begin
      var lOutput := Path.Combine(fPath, Output, lFile.TargetFN);
      if File.Exists(Path.ChangeExtension(lOutput, '.md')) then
        File.Delete(Path.ChangeExtension(lOutput, '.md'));
      if File.Exists(lOutput) then
        File.Delete(lOutput);
      fFiles.Remove(lPair.Key);
    end;
  end;

  var lSignature := String.Join(#10, fFiles.OrderBy(p -> p.Key, StringComparer.Ordinal).Select(p ->
    p.Key+'|'+p.Value.Properties['index']+'|'+p.Value.Title+'|'+p.Value.Properties['nav-group']+'|'+
    String.Join(',', p.Value.NavigationFlags.OrderBy(f -> f, StringComparer.OrdinalIgnoreCase))));
  var lChanged := assigned(fNavigationSignature) and (fNavigationSignature ≠ lSignature);
  fNavigationSignature := lSignature;
  if lChanged then begin
    for each lFile in fFiles.Values.ToList do
      MarkNavigationUpdated(lFile);
  end;
end;

method Project.ExcludeNavigation(aFile: ProjectFile; aEntry: String);
begin
  var lPath := aEntry.TrimStart('!');
  if lPath.StartsWith('@mount ') then begin
    lPath := lPath.Substring(7);
    var lAs := lPath.IndexOf(' as ', StringComparison.InvariantCultureIgnoreCase);
    var lSource := ResolveMountSource(aFile, if lAs ≥ 0 then lPath.Substring(0, lAs).Trim else lPath);
    if lAs ≥ 0 then begin
      lPath := ResolveSitePath(aFile, lPath.Substring(lAs+4).Trim);
    end
    else if lSource.EndsWith('/') or fFiles.ContainsKey(lSource.TrimEnd('/')+'/index.md') then begin
      lPath := Path.Combine(NavigationChildBase(aFile), Path.GetFileName(lSource.TrimEnd('/'))).Replace('\', '/');
    end
    else begin
      lPath := MountedRelativeFN(aFile, lSource, nil);
    end;
  end
  else begin
    var lSpace := lPath.IndexOf(' ');
    if lSpace ≥ 0 then
      lPath := lPath.Substring(0, lSpace);
    var lAnchor := lPath.IndexOf('#');
    if lAnchor ≥ 0 then
      lPath := lPath.Substring(0, lAnchor);
    lPath := ResolveSitePath(aFile, lPath);
  end;
  for each lTarget in ExpandFiles(lPath).ToList do begin
    var lKey := lTarget.TrimStart('/');
    var lPrefix := if lKey.EndsWith('/index.md') then lKey.Substring(0, lKey.Length-8)
    else if lKey.EndsWith('.md') then lKey.Substring(0, lKey.Length-3)+'/'
    else lKey.TrimEnd('/')+'/';
    for each lFile in fFiles.Values.Where(f -> (length(f.MountedFrom) > 0) and
      ((f.RelativeFN.Replace('\', '/') = lKey) or f.RelativeFN.Replace('\', '/').StartsWith(lPrefix))).ToList do
      fExcludedMountedPages.Add(lFile.RelativeFN.Replace('\', '/'));
  end;
end;

method Project.MarkNavigationUpdated(aFile: ProjectFile);
begin
  if aFile.IncludeFile then
    exit;
  aFile.BuildDate := DateTime.MinValue;
  var lRevision := DateTime.UtcNow;
  aFile.IncludeUpdateDate := if lRevision > aFile.UpdateDate then lRevision else aFile.UpdateDate.AddTicks(1);
  FileUpdated:Invoke(aFile.RelativeFN, aFile.TargetURL);
end;

method Project.get_Review: String;
begin
  var sb := new StringBuilder;
  //var sbrel := new StringBuilder;
  var lGroupings := Files.GroupBy(a -> a.Value.reviewstatus.Trim.ToLowerInvariant).Where(a -> a.Key <> 'ignore').OrderBy(a -> a.Key).ToArray;
  sb.AppendLine('<h4>TOC</h4><ul>');
  for each el in lGroupings do begin
    var lKey := el.Key;
    if String.IsNullOrEmpty(lKey) then
      lKey := 'missing';
    sb.AppendLine('<li><a href="#'+lKey+'">'+lKey+'</a></li>');
  end;
  sb.AppendLine('</ul>');
  fContext.CurrentFile := Files['index.md'];
  for each el in lGroupings do begin
    var lKey := el.Key;
    if String.IsNullOrEmpty(lKey) then
      lKey := 'missing';
    sb.Append('<h2 id="'+lKey+'">');
    sb.Append(lKey);
    sb.AppendLine('</h2>');
    for each entry in el do begin
      if (lKey = 'missing') and (entry.Value.IncludeFile) then
        continue;
      if edit then
        sb.Append('<a href="/__edit/editor.html?path='+entry.Value.RelativeFN.Replace('\', '/')+'">(edit)</a> ');
      sb.Append('<a href="docsgen://action=edit&url=file://'+entry.Value.FullFN.Replace('\', '/')+'">(edit externally)</a> ');
      if entry.Value.IncludeFile then begin
        sb.Append((if String.IsNullOrEmpty(entry.Value.Title:Trim) then '(no title '+entry.Value.RelativeFN+')' else StripHtml(entry.Value.Title))+' '+StripHtml(entry.Value.reviewparameter));
        sb.Append('<br/>');
      end
      else begin
        sb.Append('<a href="');
        sb.Append(entry.Value.TargetURL);
        sb.Append('">'+(if String.IsNullOrEmpty(entry.Value.Title:Trim) then '(no title '+entry.Value.RelativeFN+')' else StripHtml(entry.Value.Title))+'</a> '+StripHtml(entry.Value.reviewparameter));
        sb.Append('<br/>');
      end;
    end;
    sb.AppendLine;
  end;
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  fReview := BaseTemplate.Render(cp);
  exit fReview;
end;

method Project.AppendUnknownTarget(aTarget: String; aFrom: String);
begin
  var lVal: HashSet<String>;
  if not fUnknownTargets.TryGetValue(aFrom, out lVal) then begin
    lVal := new HashSet<String>;
    fUnknownTargets.Add(aFrom, lVal);
  end;
  lVal.Add(aTarget);
end;

method Project.BuildMarkdown(aFilename: String := nil; aBaseURL: String := nil);
begin
  if length(aFilename) = 0 then
    aFilename := Path.Combine(fPath, Output, 'index_all.md');
  aFilename := Path.GetFullPath(aFilename);
  var lProjectRoot := Path.GetFullPath(fPath).TrimEnd(Path.DirectorySeparatorChar)+Path.DirectorySeparatorChar;
  if aFilename.StartsWith(lProjectRoot, StringComparison.OrdinalIgnoreCase) then begin
    var lRelative := aFilename.Substring(lProjectRoot.Length);
    // An export in the source tree must not become an input on the next build.
    if not Path.GetDirectoryName(lRelative).Split(Path.DirectorySeparatorChar).Any(p -> p.StartsWith('_') or p.StartsWith('.')) then
      raise new ArgumentException('Markdown output inside the project must be in an excluded folder, such as _site.');
  end;
  if fFiles.Values.Any(f -> Path.GetFullPath(EffectiveFullFN(f)).Equals(aFilename, StringComparison.OrdinalIgnoreCase)) then
    raise new ArgumentException('Markdown output must not overwrite a documentation source file.');

  if length(aBaseURL) = 0 then
    aBaseURL := Settings.Get('markdown-base-url');
  if length(aBaseURL) > 0 then begin
    var lBaseURI: Uri;
    if not Uri.TryCreate(aBaseURL, UriKind.Absolute, out lBaseURI) or
      not (lBaseURI.Scheme in ['http', 'https']) or
      (length(lBaseURI.Query) > 0) or (length(lBaseURI.Fragment) > 0) then
      raise new ArgumentException('The Markdown base URL must be an absolute HTTP(S) site root without a query or fragment.');
    aBaseURL := lBaseURI.AbsoluteUri.TrimEnd('/');
  end;

  BuildNavRoot;
  var lPreviousFile := fContext.CurrentFile;
  var lPreviousSingleFile := fContext.SingleFile;
  var lVisited := new HashSet<String>(StringComparer.Ordinal);
  var lContent := new StringBuilder;
  lContent.AppendLine('# '+StripHtml(title));
  lContent.AppendLine;
  lContent.AppendLine('<!-- docsgen:markdown-v1 -->');
  lContent.AppendLine;
  try
    // Keep the ordinary page context for includes and Liquid URL expressions.
    fContext.SingleFile := false;
    for each lEntry in fContext.nav do
      AppendMarkdownNavigation(lEntry, lContent, lVisited, aBaseURL);
    // Published pages need not appear in navigation. Use ordinal order for reproducible exports.
    for each lFile in fFiles.Values.OrderBy(f -> f.RelativeFN.Replace('\', '/'), StringComparer.Ordinal) do
      AppendMarkdownPage(lFile, lContent, lVisited, aBaseURL);
  finally
    fContext.CurrentFile := lPreviousFile;
    fContext.SingleFile := lPreviousSingleFile;
  end;

  if fLogger.HasErrors then
    raise new InvalidOperationException('Markdown export failed; see the documentation errors above.');
  Directory.CreateDirectory(Path.GetDirectoryName(aFilename));
  File.WriteAllText(aFilename, lContent.ToString.Replace(#13#10, #10).Replace(#13, #10), new UTF8Encoding(false));
  fLogger.Info('Exported '+lVisited.Count+' Markdown pages to '+aFilename);
end;

method Project.AppendMarkdownNavigation(aEntry: TocEntry; aContent: StringBuilder; aVisited: HashSet<String>; aBaseURL: String);
begin
  AppendMarkdownPage(aEntry.File, aContent, aVisited, aBaseURL);
  for each lChild in aEntry.children do
    AppendMarkdownNavigation(lChild, aContent, aVisited, aBaseURL);
end;

method Project.AppendMarkdownPage(aFile: ProjectFile; aContent: StringBuilder; aVisited: HashSet<String>; aBaseURL: String);
begin
  if aFile.IncludeFile or aFile.Hidden then
    exit;
  if (Settings.Get('markdown-skip-generated').IfNullOrEmpty('false') = 'true') and (aFile.reviewstatus = 'auto') then
    exit;
  for each lPattern in Settings.Get('markdown-skip').IfNullOrEmpty('').Replace('\', '/').Split([';'], StringSplitOptions.RemoveEmptyEntries) do
    if MatchString(lPattern.Trim, aFile.RelativeFN.Replace('\', '/')) then
      exit;
  if not aVisited.Add(aFile.TargetURL) then
    exit;

  fContext.CurrentFile := aFile;
  var lParameters := new DotLiquid.RenderParameters;
  lParameters.Registers := new DotLiquid.Hash;
  lParameters.Registers.Add('__project', self);
  lParameters.Registers['file_system'] := self;
  lParameters.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  lParameters.RethrowErrors := true;
  var lResolved := DotLiquid.Template.Parse(aFile.Content).Render(lParameters);
  var lPath := aFile.RelativeFN.Replace('\', '/');
  var lURL := coalesce(aBaseURL, '')+aFile.TargetURL;
  var lTitle := coalesceEmpty(aFile.Properties['page_title'], aFile.Title, lPath);

  aContent.AppendLine('<!-- docsgen:page-begin '+Uri.EscapeDataString(lPath)+' -->');
  aContent.AppendLine('# '+StripHtml(lTitle));
  aContent.AppendLine;
  aContent.AppendLine('Source: [View original page](<'+lURL.Replace(' ', '%20').Replace('<', '%3C').Replace('>', '%3E')+'>)');
  aContent.AppendLine;
  aContent.AppendLine('Document: '+DotLiquid.StandardFilters.Escape(lPath));
  aContent.AppendLine;
  aContent.AppendLine(lResolved.TrimEnd(#13, #10));
  aContent.AppendLine;
  aContent.AppendLine('<!-- docsgen:page-end -->');
  aContent.AppendLine;
end;

method Project.BuildSingleFile(aOut: String);
begin
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.Registers["file_system"] := self;

  var sbrel := new StringBuilder;
  for each el in fContext.nav do
    AppendSingleFileContent(el, sbrel);

  fHeadings.Clear;
  Context.CurrentFile := fContext.nav[0].File;
  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.LocalVariables['content'] := sbrel.ToString;
  cp.LocalVariables['showedit'] := false;
  File.WriteAllText(Path.Combine(aOut, 'index_all.html'), SingleFileTemplate.Render(cp));

end;

method Project.AppendSingleFileContent(aToc: TocEntry; sb: StringBuilder);
begin
  if singlefileskip.Contains(aToc.File.RelativeFN.Replace('\', '/')) then
    exit;

  fContext.SingleFile := true;
  fContext.CurrentFile := aToc.File;
  sb.AppendLine('<h1 id="'+aToc.File.TargetURL.Replace('/', '-').Replace('.html', '')+'">'+DotLiquid.StandardFilters.Escape(aToc.title)+'</h1>');
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  var lResolved := DotLiquid.Template.Parse(aToc.File.Content).Render(cp);
  sb.AppendLine('<div class="newpage">');
  sb.Append(RenderMarkdown(lResolved));
  sb.AppendLine('</div>');
  for each el in aToc.children do
    AppendSingleFileContent(el, sb);
  fContext.SingleFile := false;
end;

method Project.GetDB(s: String): IDbConnection;
begin
  if File.Exists(s) then
    File.Delete(s);

  var lDatabase := new Microsoft.Data.Sqlite.SqliteConnection('Data Source='+s+';');
  lDatabase.Open;
  result := lDatabase;
end;

method Project.CreateDashIndex(aFN: String);
begin
  using dc := GetDB(aFN) do begin
    var trans := dc.BeginTransaction;
    using db: IDbCommand := dc.CreateCommand do begin
      db.CommandText := 'CREATE TABLE searchIndex(id INTEGER PRIMARY KEY, name TEXT, type TEXT, path TEXT)';
      db.ExecuteNonQuery;
      db.CommandText := 'CREATE UNIQUE INDEX anchor ON searchIndex (name, type, path)';
      db.ExecuteNonQuery;

      db.CommandText := 'insert into searchIndex (name, type, path) values (@name, @type, @path)';
      db.Prepare;
      var lName := db.CreateParameter();
      lName.ParameterName := '@name';
      db.Parameters.Add(lName);
      var lType := db.CreateParameter();
      lType.ParameterName := '@type';
      db.Parameters.Add(lType);
      var lPath := db.CreateParameter();
      lPath.ParameterName := '@path';
      db.Parameters.Add(lPath);

      for each el in fFiles do begin
        if el.Value.Toc = nil then
          continue;
        var lTypeN := el.Value.Properties['dash_type'];
        if String.IsNullOrEmpty(lTypeN) then
          lTypeN := 'Guide';
        if not String.IsNullOrEmpty(el.Value.Properties['page_title']) then
          lName.Value := el.Value.Properties['page_title']
        else if not String.IsNullOrEmpty(el.Value.Properties['unique_title']) then
          lName.Value := el.Value.Properties['unique_title']
        else
          lName.Value := el.Value.Title;
        if not String.IsNullOrEmpty(el.Value.Properties.Get('unique_title_suffix')) then
          lName.Value := lName.Value+" "+el.Value.Properties.Get('unique_title_suffix').TrimStart;

        lName.Value := String(lName.Value): Replace('&lt;', '<');
        lType.Value := lTypeN;
        lPath.Value := el.Value.TargetURL.Substring(1);
        db.ExecuteNonQuery;
        for each elv in coalesce(el.Value.Properties['keywords'], '').Split([';', ','], StringSplitOptions.RemoveEmptyEntries) do begin
          var m := elv.Trim;
          if m <> '' then begin
            lName.Value := m;
            lName.Value := String(lName.Value): Replace('&lt;', '<');
            db.ExecuteNonQuery;
          end;
        end;
      end;
    end;
    trans.Commit;
  end;
end;

method Project.get_Keywords: String;
begin
  var sb := new StringBuilder;
  var m := Files.SelectMany(a -> coalesce(a.Value.Properties.Get('keywords'): Split([';', ','], StringSplitOptions.RemoveEmptyEntries), new String[0]),(a, v) -> new class(a := a.Value, v)).Where(a -> a.v <> '');
  sb.AppendLine('<h4>Keywords</h4><ul>');
  for each d in m.GroupBy(a -> a.v).OrderBy(a -> a.Key.ToLowerInvariant) do begin
    sb.AppendLine('<li>');

    sb.Append(d.Key);
    sb.Append(' ');
    for each el in d do begin
      if edit then
        sb.Append('<a href="/__edit/editor.html?path='+el.a.RelativeFN.Replace('\', '/')+'">(edit)</a> ');
      sb.Append('<a href="docsgen://action=edit&url=file://'+el.a.FullFN.Replace('\', '/')+'">(edit externally)</a> ');
      if el.a.IncludeFile then begin
        sb.Append('/'+el.a.RelativeFN.Replace('\', '/')+' '+(if String.IsNullOrEmpty(el.a.Title:Trim) then '' else StripHtml(el.a.Title)));
      end
      else begin
        sb.AppendLine('<a href="'+el.a.TargetURL);

        sb.Append('">/'+el.a.RelativeFN.Replace('\', '/')+' '+(if String.IsNullOrEmpty(el.a.Title:Trim) then '' else StripHtml(el.a.Title))+'</a> ');
      end;
    end;
    sb.AppendLine('</li>');
  end;
  sb.AppendLine('</ul>');
  fContext.CurrentFile := Files['index.md'];
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  var lKeywords := BaseTemplate.Render(cp);
  exit lKeywords;

end;

method Project.BackgroundGenerate;
begin
  fBackgroundWait := new System.Threading.AutoResetEvent(false);
  fBackgroundList := new Queue<ProjectFile>();
  var tp := new System.Threading.Thread(-> begin
    loop begin
      var lItem: ProjectFile;
      locking fBackgroundList do begin
        if fBackgroundList.Count = 0 then
          lItem := nil
        else begin
          lItem := fBackgroundList.Dequeue;
        end;
      end;
      if lItem <> nil then begin
        try
          locking self do
            BuildIfNeeded(lItem);
        except
        end;
        System.Threading.Thread.Sleep(10);
      end
      else
        fBackgroundWait.WaitOne;
    end;
  end);
  tp.Name := 'Background Builder';
  tp.Priority := System.Threading.ThreadPriority.Lowest;
  tp.IsBackground := true;
  tp.Start;
  for each el in fFiles.Select(a -> a.Value) do
    BackgroundGenerate(el);
end;

method Project.BackgroundGenerate(pf: ProjectFile);
begin
  Logger.Debug('Starting background generate for '+pf.RelativeFN);

  locking fBackgroundList do
    fBackgroundList.Enqueue(pf);
  fBackgroundWait.Set;
end;

method Project.InvalidateIncludedFiles(aFile: ProjectFile);
begin
  var lChanged := false;
  for each lInclude in aFile.IncludeDates.ToList do begin
    var lDate := if File.Exists(lInclude.Key) then File.GetLastWriteTimeUtc(lInclude.Key) else DateTime.MinValue;
    if lDate ≠ lInclude.Value then begin
      aFile.IncludeDates[lInclude.Key] := lDate;
      lChanged := true;
    end;
  end;
  if not lChanged then
    exit;

  // Keep disk timestamps separate from the revision used by browser update checks.
  aFile.BuildDate := DateTime.MinValue;
  var lRevision := DateTime.UtcNow;
  aFile.IncludeUpdateDate := if lRevision > aFile.UpdateDate then lRevision else aFile.UpdateDate.AddTicks(1);
  FileUpdated:Invoke(aFile.RelativeFN, aFile.TargetURL);
end;

method Project.BuildIfNeeded(aFile: ProjectFile);
begin
  // A queued builder may still hold an alias removed or replaced by a refresh.
  var lCurrent: ProjectFile;
  if not fFiles.TryGetValue(aFile.RelativeFN.Replace('\', '/'), out lCurrent) then
    exit;
  aFile := lCurrent;
  InvalidateIncludedFiles(aFile);
  var date := System.IO.File.GetLastWriteTimeUtc(EffectiveFullFN(aFile));
  Logger.Debug('Date: '+date);
  if aFile.BuildDate < date then begin
    if aFile.LoadDate < date then begin
      Logger.Info('Forcing refresh because of potential mono bug');
      Refresh;
      if not fFiles.TryGetValue(aFile.RelativeFN.Replace('\', '/'), out lCurrent) then
        exit;
      aFile := lCurrent;
    end;
    GenerateFile(aFile);
  end;
end;

method Project.get_Missing: String;
begin
  var sb := new StringBuilder;

  var lMissingPages := fUnknownTargets.SelectMany(a -> a.Value,(a, b) -> new class(caller := a.Key, missing := b)).GroupBy(a -> a.missing, a -> a.caller).OrderBy(a -> a.Key.Trim('/')).ToList;
  sb.Append($"<h2>Missing Pages</h2>");
  sb.Append($"{lMissingPages.Count} pages are missing.");
  sb.Append($"<ul>");
  for each d in lMissingPages do begin
    sb.Append($"<li>");
    sb.Append($"<b>{d.Key.Trim('/')}</b>");
    if edit then begin
      sb.Append(" &mdash; ");
      sb.Append($"<a href='/__edit/__create?file={d.Key.Replace("\", "/")}'>(create file)</a> ");
      sb.Append($"<a href='/__edit/__create?folder={d.Key.Replace('\', '/')}'>(create folder)</a> ");
    end;
    sb.AppendLine('<ul>');
    for each el in d.OrderBy(a -> a.Trim('/')) do begin
      var pf: ProjectFile;
      fFiles.TryGetValue(el.Replace('\', '/'), out pf);
      if pf = nil then begin
        sb.Append('<li>');
        sb.Append(el);
        sb.Append('</li>');
        continue;
      end;
      sb.Append('<li>');
      if pf.IncludeFile then
        sb.Append($"/{pf.RelativeFN.Replace('\','/').Trim('/')}")
      else
        sb.Append($"<a href='{pf.TargetURL}'>{pf.RelativeFN.Replace("\","/").Trim('/')}</a>");
      if edit then begin
        sb.Append(" &mdash; ");
        sb.Append('<a href="/__edit/editor.html?path='+pf.RelativeFN.Replace('\', '/')+'"  target="blank">(edit)</a> ');
        sb.Append('<a href="docsgen://action=edit&url=file://'+pf.FullFN.Replace('\', '/')+'"  target="blank">(edit externally)</a> ');
      end;
      sb.Append('</li>');
    end;
    sb.AppendLine('</ul>');
  end;
  sb.Append($"</ul>");

  sb.Append($"<hr>");
/*
  sb.Append($"<h2>Pages with Broken Links</h2>");
  sb.Append($"{fUnknownTargets.Count} pages have broken links.");
  sb.Append($"<ul>");
  for each el in fUnknownTargets.OrderBy(a -> a.Key.Trim('/')) do begin
    fFiles.TryGetValue(el.Key.Replace('\', '/'), out var pf);
    if pf = nil then begin
      sb.Append($"<li>{el.Key.Trim('/')}</li>");
      continue;
    end;
    sb.Append($"<li>");
    if pf.IncludeFile then
      sb.Append($"/{pf.RelativeFN.Replace('\','/').Trim('/')}")
    else
      sb.Append($"<a href='{pf.TargetURL}'>{pf.RelativeFN.Replace("\","/").Trim('/')}</a>");
    if edit then begin
      sb.Append(" &mdash; ");
      sb.Append('<a href="/__edit/editor.html?path='+ pf.RelativeFN.Replace('\', '/') +'">(edit)</a> ');
      sb.Append('<a href="docsgen://action=edit&url=file://'+ pf.FullFN.Replace('\', '/') +'">(edit externally)</a> ');
    end;
    sb.Append($"<ul>");
    for each d in el.Value.OrderBy(a->a.Trim('/')) do begin
      sb.Append($"<li>");
      sb.Append($"<b>{d.Trim('/')}</b>");
      if edit then begin
        sb.Append(" &mdash; ");
        sb.Append($"<a href='/__edit/__create?file={d.Replace("\", "/")}'>(create file)</a> ");
        sb.Append($"<a href='/__edit/__create?folder={d.Replace('\', '/')}'>(create folder)</a> ");
      end;
      sb.Append($"</li>");
    end;
    sb.Append($"</ul>");
    sb.Append($"</li>");
  end;
  sb.Append($"</ul>");
*/

  fContext.CurrentFile := Files['index.md'];
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  var lKeywords := BaseTemplate.Render(cp);
  exit lKeywords;

end;

method Project.get_Flags: String;
begin
  var sb := new StringBuilder;
  //var sbrel := new StringBuilder;
  var m := Files.SelectMany(a -> coalesce(a.Value.Properties.Get('flags'): Split([';', ','], StringSplitOptions.RemoveEmptyEntries), new String[0]),(a, v) -> new class(a := a.Value, v)).Where(a -> a.v <> '').GroupBy(a -> a.v, a -> a.a);
  sb.AppendLine('<h4>TOC</h4><ul>');

  for each el in m do begin
    var lKey := el.Key;
    sb.AppendLine('<li><a href="#'+lKey+'">'+lKey+'</a></li>');
  end;
  sb.AppendLine('</ul>');
  fContext.CurrentFile := Files['index.md'];
  for each el in m do begin
    var lKey := el.Key;
    if String.IsNullOrEmpty(lKey) then
      lKey := 'missing';
    sb.Append('<h2 id="'+lKey+'">');
    sb.Append(lKey);
    sb.AppendLine('</h2>');
    for each entry in el do begin
      if (lKey = 'missing') and (entry.IncludeFile) then
        continue;
      if edit then
        sb.Append('<a href="/__edit/editor.html?path='+entry.RelativeFN.Replace('\', '/')+'">(edit)</a> ');
      sb.Append('<a href="docsgen://action=edit&url=file://'+entry.FullFN.Replace('\', '/')+'">(edit externally)</a> ');
      if entry.IncludeFile then begin
        sb.Append(entry.RelativeFN.Replace('\', '/')+' '+(if String.IsNullOrEmpty(entry.Title:Trim) then '' else StripHtml(entry.Title))+'<br/>');
      end
      else begin
        sb.Append('<a href="');
        sb.Append(entry.TargetURL);
        sb.Append('">/'+entry.RelativeFN.Replace('\', '/')+' '+(if String.IsNullOrEmpty(entry.Title:Trim) then '' else StripHtml(entry.Title))+'</a> ');
        sb.Append('<br/>');
      end;
    end;
    sb.AppendLine;
  end;
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  fReview := BaseTemplate.Render(cp);
  exit fReview;
end;

method Project.ExecuteSQLCommand(aConn: IDbConnection; aTrans: IDbTransaction; aCMD: String; aNames: array of String := nil; aValues: array of Object := nil; aLastInsertId: Boolean := false): Int64;
begin
  using db := aConn.CreateCommand do begin
    db.Transaction := aTrans;
    db.CommandText := aCMD;
    for each el in aNames index n do begin
      var par := db.CreateParameter();
      par.ParameterName := '@'+el;
      if assigned(aValues[n]) then
        par.Value := aValues[n]
      else
        par.Value := DBNull.Value;
      db.Parameters.Add(par);
    end;
    result := db.ExecuteNonQuery;
    if aLastInsertId then begin
      db.Parameters.Clear;
      db.CommandText := 'select last_insert_rowid()';
      exit Convert.ToInt64(db.ExecuteScalar);
    end;
  end;
end;

method Project.BuildHelpDB(aFN, aTargetURL, aIcon: String);
begin
  BuildNavRoot;
  using dc := GetDB(aFN) do begin
    var trans := dc.BeginTransaction;
    ExecuteSQLCommand(dc, trans, 'create table info (version integer, title varchar (1024), css text, image blob, rooturl varchar(2048))');
    ExecuteSQLCommand(dc, trans, 'create table document (id integer, url varchar(2048), type int, name varchar(1024), parentid int null, haschildren bool, parentindex int null, primary key (id))');
    ExecuteSQLCommand(dc, trans, 'create table keyword (document bigint, keyword varchar (1024), keywordtype int)');
    ExecuteSQLCommand(dc, trans, 'create index  if not exists keyword_keywordtype on keyword (keyword,keywordtype);');
    ExecuteSQLCommand(dc, trans, 'create index if not exists doc_parent on document (parentid);');
    ExecuteSQLCommand(dc, trans, 'insert into info (version, title, rooturl) values (20180113, @v, @q)',['v', 'q'],[title, aTargetURL]);
    if not String.IsNullOrEmpty(aIcon) then
      ExecuteSQLCommand(dc, trans, 'update info set image=@v',['v'],[File.ReadAllBytes(aIcon)]);

    var ids := new Dictionary<String, Int64>;
    for each el in Files do begin
      var lTypeN := el.Value.Properties['dash_type'];

      var lTypeID := 0;
      case lTypeN:ToLowerInvariant() of
        'unknown': lTypeID := 0;
        'alias': lTypeID := 1;
        'class': lTypeID := 2;
        'const': lTypeID := 3;
        'delegate': lTypeID := 4;
        'enum': lTypeID := 5;
        'event': lTypeID := 6;
        'extension': lTypeID := 7;
        'extensionmethod': lTypeID := 8;
        'field': lTypeID := 9;
        'generic': lTypeID := 10;
        'interface': lTypeID := 11;
        'keyword': lTypeID := 12;
        'method': lTypeID := 13;
        'namespace': lTypeID := 14;
        'pointer': lTypeID := 15;
        'property': lTypeID := 16;
        'record', 'valuetype': lTypeID := 17;
        'function': lTypeID := 18;
        'block': lTypeID := 19;
        'type': lTypeID := 20;
        else
          if Int32.TryParse(lTypeN, out var n) then
            lTypeID := n;
      end;

      var lName: String;
      //if not String.IsNullOrEmpty(el.Value.Properties['page_title']) then
        //lName := el.Value.Properties['page_title']
      //else
      //if not String.IsNullOrEmpty(el.Value.Properties['unique_title']) then
        //lName := el.Value.Properties['unique_title']
      //else
      lName := el.Value.Title;
      //if not String.IsNullOrEmpty(el.Value.Properties.Get('unique_title_suffix')) then
        //lName := lName + " "+el.Value.Properties.Get('unique_title_suffix').TrimStart;
      if el.Key = '404.md' then
        continue;
      var lURL := aTargetURL+el.Value.TargetURL;
      var id := ExecuteSQLCommand(dc, trans,
        'insert into document (url, name, type, parentid) values (@url, @title ,@type, @parentid)',
        ['url', 'title', 'type', 'parentid'],
        [lURL, lName, lTypeID,
        if el.Key = 'index.md' then 0 else nil], true);
      ids.Add(el.Value.RelativeFN, id);
      var lKWD := new List<String>;
      lKWD.Add(lName);
      for each elv in coalesce(el.Value.Properties['keywords'], '').Split([';', ','], StringSplitOptions.RemoveEmptyEntries) do begin
        var m := elv.Trim;
        if m <> '' then begin
          lKWD.Add(m);
        end;
      end;
      for each elv in coalesce(el.Value.Properties['keyword'], '').Split([';', ','], StringSplitOptions.RemoveEmptyEntries) do begin
        var m := elv.Trim;
        if m <> '' then begin
          lKWD.Add(m);
        end;
      end;
      for each item in lKWD do
        ExecuteSQLCommand(dc, trans, 'insert into keyword (document, keyword, keywordtype) values (@doc, @kwd, 0)',
          ['doc', 'kwd'],
          [id, item]);
    end;
    for each el in Files do begin
      var lPar := el.Value:Toc:Parent;
      if lPar = nil then
        continue;

      ExecuteSQLCommand(dc, trans, 'update document set parentid=@pid, parentindex=@pidx where id=@id',
        ['id', 'pid', 'pidx'],
        [ids[el.Value.RelativeFN], ids[lPar.File.RelativeFN], lPar.children.IndexOf(el.Value.Toc)]);
    end;

    ExecuteSQLCommand(dc, trans, 'update document set haschildren = (case when exists (select * from document d2 where d2.parentid=document.id) then 1 else 0 end)');

    trans.Commit;
  end;
end;

constructor TocEntry(aParent: TocEntry; aContext: Context; aFile: ProjectFile);
begin
  fParent := aParent;
  fContext := aContext;
  fFile := aFile;
  title := fFile.Title;
  fContext.CurrentFile := aFile;
end;

method TocEntry.RenderStatus: String;
begin
  var lStatus := fFile.reviewstatus;
  if lStatus = '' then
    exit '<span class="reviewstatus" style="color: red">[MIS]</span> ';
  lStatus := lStatus.ToLowerInvariant;
  case lStatus of
    'ignore': exit '';
    'hidden': exit '<span class="reviewstatus" style="color: fuchsia">[HID]</span> ';
    'new': exit '<span class="reviewstatus" style="color: red">[NEW]</span> ';
    'reviewed': exit '<span class="reviewstatus" style="color: green">[OKE]</span> ';
    'needs-review': exit '<span class="reviewstatus" style="color: maroon">[REV]</span> ';
    'tech-review': exit '<span class="techreviewstatus" style="color: orange">[TEC]</span> ';
    'wip': exit '<span class="reviewstatus" style="color: DeepPink">[WIP]</span> ';
    'auto': exit '<span class="reviewstatus" style="color: yellow">[AUT]</span> ';
    else
      exit '<span class="reviewstatus" style="color: blue">[UNK]</span> ';
  end;
end;

method Context.MakeRelative(s: String): String;
begin
  if CurrentFile.Absolute then
    exit s;
  if s.StartsWith('/') then begin
    s := s.Substring(1);
    if not SingleFile then
      for i: Integer := 0 to CurrentFile.TargetURL.Count(a -> a = '/')-2 do
        s := '../'+s;
    if length(s) = 0 then
      exit '.';
  end;
  exit s;
end;

method Context.get_pathdown: sequence of TocEntry;
begin
  var lRes := new List<TocEntry>;
  var lWork := CurrentFile.Toc;
  while assigned(lWork:Parent) do begin
    lRes.Add(lWork.Parent);
    lWork := lWork.Parent;
  end;
  if (lRes.Count = 0) and (self.nav[0].File <> CurrentFile) then
    lRes.Add(self.nav[0]);
  lRes.Reverse;
  exit lRes;
end;

method Context.get_extra_css: List<String>;
begin
  result := new List<String>;
  for each el in self.CurrentFile.Properties['extra_css']:Split([','], StringSplitOptions.RemoveEmptyEntries) do
    result.Add(self.MakeRelative(el));
  for each el in self.project['extra_css']:Split([','], StringSplitOptions.RemoveEmptyEntries) do
    result.Add(self.MakeRelative(el));
end;

method Context.get_extra_javascript: List<String>;
begin
  result := new List<String>;
  for each el in self.CurrentFile.Properties['extra_javascript']:Split([','], StringSplitOptions.RemoveEmptyEntries) do
    result.Add(self.MakeRelative(el));
  for each el in self.project['extra_javascript']:Split([','], StringSplitOptions.RemoveEmptyEntries) do
    result.Add(self.MakeRelative(el));
end;

method Context.MakeAbsolute(s: String): String;
begin
  if s.StartsWith('/') then
    exit s;
  s := Path.Combine(Path.GetDirectoryName(CurrentFile.RelativeFN), s).Replace('\', '/');
  if s.Contains('/..') then begin
    s := ResolvePath(s);
  end;
  exit s;
end;

class method Context.ResolvePath(s: String): String;
begin
  var lItems := s.Split(['/']).ToList;
  loop begin
    var i := lItems.FindIndex(1, a -> a = '..');
    if i = -1 then
      break;
    lItems.RemoveAt(i-1);
    lItems.RemoveAt(i-1);
  end;
  loop begin
    var i := lItems.FindIndex(1, a -> a = '.');
    if i = -1 then
      break;
    lItems.RemoveAt(i);
  end;
  exit String.Join('/', lItems);
end;

method Context.get_previous_page: TocEntry;
begin
  var lte := CurrentFile.Toc;
  if lte = nil then
    exit;
  var prev := lte;
  lte := lte.Parent;
  var lIndex := 0;

  if lte <> nil then begin
    lIndex := lte.children.IndexOf(prev)-1;
    for i: Integer := lIndex downto 0 do
      if String.IsNullOrEmpty(lte.children[i].anchor) then begin
        lte := lte.children[i];
        loop begin
          var lnewlte: TocEntry := nil;
          for j: Integer := lte.children.Count-1 downto 0 do begin
            if String.IsNullOrEmpty(lte.children[j].anchor) then begin
              lnewlte := lte.children[j];
              break;
            end;
          end;
          if lnewlte = nil then
            break;
          lte := lnewlte;
        end;
        exit lte;
      end;
    exit lte;
  end;
end;

method Context.get_next_page: TocEntry;
begin
  var lte := CurrentFile.Toc;
  if lte = nil then
    exit;
  if lte.children.Count > 0 then begin
    for i: Integer := 0 to lte.children.Count-1 do
      if String.IsNullOrEmpty(lte.children[i].anchor) then
        exit lte.children[i];
  end;
  var prev := lte;
  lte := lte.Parent;
  var lIndex := 0;

  while lte <> nil do begin
    lIndex := lte.children.IndexOf(prev)+1;
    for i: Integer := lIndex to lte.children.Count-1 do
      if String.IsNullOrEmpty(lte.children[i].anchor) then
        exit lte.children[i];
    prev := lte;
    lte := lte.Parent;
  end;
end;

method ChildPages.Initialize(tagName, markup: String; tokens: List<String>);
begin
  fGroup := markup.Trim.Trim(['"', '''']);
end;

method ChildPages.Render(context: DotLiquid.Context; &result: TextWriter);
begin
  var lProject := Project(context.Registers['__project']);
  var lChildren := lProject.Context.CurrentFile.Toc:children;
  if not assigned(lChildren) then
    exit;
  var lPages := lChildren.Where(c -> (length(c.anchor) = 0) and not c.File.IncludeFile and
    ((length(fGroup) = 0) or (c.File.Properties['nav-group'] = fGroup))).ToList;
  if lPages.Count = 0 then
    exit;
  &result.WriteLine;
  if length(fGroup) > 0 then begin
    &result.WriteLine('### '+fGroup);
    &result.WriteLine;
  end;
  for each lChild in lPages do
    &result.WriteLine('* ['+Project.StripHtml(lChild.title).Replace('[', '\[').Replace(']', '\]')+']('+lProject.Context.MakeRelative('/'+lChild.File.RelativeFN.Replace('\', '/'))+')'+
      if length(lChild.File.Properties['nav-note']) > 0 then ' '+lChild.File.Properties['nav-note'] else '');
  &result.WriteLine;
end;

method Todo.Initialize(tagname: String; markup: String; tokens: List<String>);
begin
  fValue := markup.Trim;
end;

method Todo.Render(context: DotLiquid.Context; &result: TextWriter);
begin
  var lProject := Project(context.Registers['__project']);
  lProject.Logger.Info('TODO: '+lProject.Context.CurrentFile.RelativeFN+': '+fValue);
  &result.Write('<font color="grey">'+fValue+'</font>');
end;

method MyNameValueCollection.ContainsKey(key: Object): Boolean;
begin
  exit not String.IsNullOrEmpty(inherited Item[key:ToString]);
end;

method Lightbox.Initialize(tagName: String; markup: String; tokens: List<String>);
begin
  var parts := markup.Split(['|'], 3);
  if parts.Length = 1 then begin
    fTarget := parts[0].Trim;
    fImg := fTarget;
    fTitle := "";
  end
  else begin
    fTarget := parts[0].Trim;
    fTitle := parts[1].Trim;
    if parts.Length = 3 then
      fImg := parts[2].Trim
    else
      fImg := fTarget
  end;
end;

method Lightbox.Render(context: DotLiquid.Context; &result: TextWriter);
begin
  var c: Integer;
  if not context.Registers.ContainsKey('lightbox_counter') then begin
    c := 0;
  end
  else begin
    Int32.TryParse(context.Registers['lightbox_counter']:ToString, out c);
  end;
  var lProject := Project(context.Registers['__project']);
  context.Registers['lightbox_counter'] := (c+1).ToString;
  &result.Write('<a href="');
  &result.Write(lProject.AdjustURL(fTarget));
  &result.Write('" data-lightbox="image-');
  &result.Write(c);
  &result.Write('" data-title="');
  &result.Write(fTitle);
  &result.Write('"><img alt="');
  &result.Write(fTitle);
  &result.Write('" src="');
  &result.Write(lProject.AdjustURL(fImg));
  &result.Write('" /></a>');
end;

method Resolve.Initialize(tagName: String; markup: String; tokens: List<String>);
begin
  fValue := markup.Trim;
end;

method Resolve.Render(context: DotLiquid.Context; &result: TextWriter);
begin
  var lProject := Project(context.Registers['__project']);
  &result.Write(lProject.AdjustURL(fValue));
end;

method MyFilters.Markdown(ctx: DotLiquid.Context; md: String): String;
begin
  var lProject := Project(ctx.Registers['__project']);
  result := lProject.RenderMarkdown(md).Trim;
  if result.StartsWith('<p>') and result.EndsWith('</p>') then
    result := result.Substring(3, result.Length-7);
end;

method Project.get_Broken: String;
begin
  var sb := new StringBuilder;
  sb.Append($"<h2>Pages with Broken Links</h2>");
  sb.Append($"{fUnknownTargets.Count} pages have broken links.");
  sb.Append($"<ul>");
  for each el in fUnknownTargets.OrderBy(a -> a.Key.Trim('/')) do begin
    fFiles.TryGetValue(el.Key.Replace('\', '/'), out var pf);
    if pf = nil then begin
      sb.Append($"<li>{el.Key.Trim('/')}</li>");
      continue;
    end;
    sb.Append($"<li>");
    if pf.IncludeFile then
      sb.Append($"/{pf.RelativeFN.Replace('\','/').Trim('/')}")
    else
      sb.Append($"<a href='{pf.TargetURL}'>{pf.RelativeFN.Replace("\","/").Trim('/')}</a>");
    if edit then begin
      sb.Append(" &mdash; ");
      sb.Append('<a href="/__edit/editor.html?path='+pf.RelativeFN.Replace('\', '/')+'">(edit)</a> ');
      sb.Append('<a href="docsgen://action=edit&url=file://'+pf.FullFN.Replace('\', '/')+'">(edit externally)</a> ');
    end;
    sb.Append($"<ul>");
    for each d in el.Value.OrderBy(a -> a.Trim('/')) do begin
      sb.Append($"<li>");
      sb.Append($"<b>{d.Trim('/')}</b>");
      if edit then begin
        sb.Append(" &mdash; ");
        sb.Append($"<a href='/__edit/__create?file={d.Replace("\", "/")}'>(create file)</a> ");
        sb.Append($"<a href='/__edit/__create?folder={d.Replace('\', '/')}'>(create folder)</a> ");
      end;
      sb.Append($"</li>");
    end;
    sb.Append($"</ul>");
    sb.Append($"</li>");
  end;
  sb.Append($"</ul>");

  fContext.CurrentFile := Files['index.md'];
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  var lKeywords := BaseTemplate.Render(cp);
  exit lKeywords;
end;

method Project.AddHRef(aTarget: String; aFrom: String);
begin
  var lVal: HashSet<String>;
  if not fHrefs.TryGetValue(aFrom, out lVal) then begin
    lVal := new HashSet<String>;
    fHrefs.Add(aFrom, lVal);
  end;
  lVal.Add(aTarget);
end;

method Project.get_HRefs: String;
begin
  var sb := new StringBuilder;

  var lPages := fHrefs.SelectMany(a -> a.Value,(a, b) -> new class(caller := a.Key, missing := b)).Where(s -> begin
    var a := s.missing.LastIndexOf('#');
    if a = -1 then
      exit false;
    var anch := s.missing.Substring(a+1); //cut first `#`
    var u := s.missing.Substring(0, a); //cut first `/`
    var hs: HashSet<String>;
    if not fKnownHrefs.TryGetValue(u, out hs) then
      exit true;
    exit not hs.Contains(anch);
  end).GroupBy(a -> a.missing, a -> a.caller).OrderBy(a -> a.Key.Trim('/')).ToList;
  sb.Append("<h2>Broken Anchors</h2>");
  sb.Append(lPages.Count.ToString+" pages with broken hrefs.");
  sb.Append("<ul>");
  for each d in lPages do begin
    sb.Append("<li>");
    sb.Append("<a href='"+d.Key+"' target='blank'>"+d.Key+"</a>");
    sb.AppendLine('<ul>');
    for each el in d.OrderBy(a -> a.Trim('/')) do begin
      var pf: ProjectFile;
      fFiles.TryGetValue(el.Replace('\', '/'), out pf);
      if pf = nil then begin
        sb.Append('<li>');
        sb.Append(el);
        sb.Append('</li>');
        continue;
      end;
      sb.Append('<li>');
      var t := pf.RelativeFN.Replace('\', '/').Trim('/');
      if pf.IncludeFile then
        sb.Append('/'+t)
      else
        sb.Append("<a href='"+pf.TargetURL+"' target='blank'>"+t+"</a>");
      if edit then begin
        sb.Append(" &mdash; ");
        sb.Append('<a href="/__edit/editor.html?path='+pf.RelativeFN.Replace('\', '/')+'" target="blank">(edit)</a> ');
        sb.Append('<a href="docsgen://action=edit&url=file://'+pf.FullFN.Replace('\', '/')+'" target="blank">(edit externally)</a> ');
      end;
      sb.Append('</li>');
    end;
    sb.AppendLine('</ul>');
  end;
  sb.Append("</ul>");

  sb.Append("<hr>");

  fContext.CurrentFile := Files['index.md'];
  var cp := new DotLiquid.RenderParameters;
  cp.Registers := new DotLiquid.Hash;
  cp.Registers.Add('__project', self);

  cp.LocalVariables := DotLiquid.Hash.FromAnonymousObject(fContext);
  cp.Registers["file_system"] := self;
  cp.LocalVariables['content'] := sb.ToString;
  cp.LocalVariables['showedit'] := false;

  var lKeywords := BaseTemplate.Render(cp);
  exit lKeywords;
end;

end.
