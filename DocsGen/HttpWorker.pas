namespace DocsGen;

interface

uses
  System.Collections.Generic,
  System.Linq,
  System.Text;

type
  WaitingRequest = public class
  public
    property Completed: System.Threading.ManualResetEventSlim := new System.Threading.ManualResetEventSlim(false); readonly;
  end;
  HttpWorker = public class
  private
    method StartUpdateCheck(aContext: HttpListenerContext);
    class method PrefersMarkdown(aAccept: String): Boolean;
    method ServeFile(aContext: HttpListenerContext; aFile: ProjectFile; aMarkdown: Boolean := false);
    method SendError(aCtx: HttpListenerContext; aCode: Integer; aReason: String; aBody: String);
    method WriteString(aCtx: HttpListenerContext; s: String);
    method SendFile(aCtx: HttpListenerContext; aFileName: String);
    method SendStream(aCtx: HttpListenerContext; aStream: System.IO.Stream; aFileName: String);
    method TrySendOtherFile(aContext: HttpListenerContext; aPath: String): Boolean;
    fProject: Project;
    fInTimer: Boolean;
    fTimer: System.Threading.Timer;
    fWaitingRequests: Dictionary<String, LinkedList<WaitingRequest>> := new Dictionary<String,LinkedList<WaitingRequest>>;
  protected
    method Editor(aContext: HttpListenerContext; aPath: String): Boolean;
    method SendHtml(aCtx: HttpListenerContext; s: String);
    method RefreshWaiting(o: Object);
  public
    property EditorToken: String;
    method Run(aContext: HttpListenerContext);
    method FileUpdated(s: String);
    constructor(aProject: Project);
  end;

implementation

constructor HttpWorker(aProject: Project);
begin
  fProject := aProject;
  fProject.FileUpdated += (a,b) -> FileUpdated(a.Replace('\', '/'));
end;

method HttpWorker.Run(aContext: HttpListenerContext);
begin
  var s := aContext.Request.Url.AbsolutePath;
  if s.StartsWith('/__editor/') then begin
    if (length(EditorToken) = 0) or (aContext.Request.QueryString['token'] <> EditorToken) then begin
      SendError(aContext, 403, 'Forbidden', 'Editor integration is private.');
      exit;
    end;
    if ((s = '/__editor/manifest') and (aContext.Request.HttpMethod = 'GET')) or
       ((s = '/__editor/refresh') and (aContext.Request.HttpMethod = 'POST')) then begin
      locking fProject do begin
        // Refresh is synchronous: a returned revision can safely be loaded.
        fProject.Refresh;
        aContext.Response.ContentType := 'application/json; charset=utf-8';
        aContext.Response.Headers['Cache-Control'] := 'no-store';
        WriteString(aContext, EditorManifest.Create(fProject));
        aContext.Response.Close;
      end;
    end else
      SendError(aContext, 405, 'Method Not Allowed', 'Unknown editor operation.');
    exit;
  end;
  if s.StartsWith('/__updatecheck') and fProject.edit then begin
    StartUpdateCheck(aContext);
    exit;
  end;
  if s.StartsWith('/__edit/') and fProject.edit then begin
    if Editor(aContext, s.Substring(8)) then exit;
  end;
  case aContext.Request.HttpMethod:ToUpperInvariant of
    'GET', 'HEAD': begin
      while s.StartsWith('/') do s := s.Substring(1);
      locking fProject do begin
        if s = '__missing.html'then begin
          try
            SendHtml(aContext, fProject.Missing);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end else
        if s = '__broken.html'then begin
          try
            SendHtml(aContext, fProject.Broken);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end else
        if s = '__brokenhrefs.html'then begin
          try
            SendHtml(aContext, fProject.HRefs);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end else
        if s = '__keywords.html'then begin
          try
            SendHtml(aContext, fProject.Keywords);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end else
        if s = '__status.html' then begin
          try
            SendHtml(aContext, fProject.Review);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end else if s = '__flags.html' then begin
          try
            SendHtml(aContext, fProject.Flags);
          except
            on e: Exception do
              SendError(aContext, 500, 'Internal Error', e.Message);
          end;
          exit;
        end;

        var lPath: ProjectFile;
        if (s = 'llms.txt') and not fProject.OtherFilesDict.Contains(s) then
          s := 'index.md';
        var lMarkdown := (s = 'index.md') or s.EndsWith('/index.md');
        if lMarkdown then
          s := s.Substring(0, s.Length-8);
        if s.EndsWith('index.html') then s := s.Substring(0, s.Length - 10);
        if s = 'favicon.ico' then begin
          if TrySendOtherFile(aContext, s) then
            exit;
          var lThemeFavicon := System.IO.Path.Combine('img', 'favicon.ico');
          if fProject.ThemeResources.Contains(lThemeFavicon) then begin
            SendStream(aContext, fProject.OpenThemeResource(lThemeFavicon), s);
            exit;
          end;
        end;
        if (s = '') and fProject.Files.TryGetValue('index.md', out lPath)  then begin
          ServeFile(aContext, lPath, lMarkdown);
          exit;
        end;
        if s.EndsWith('/') then begin
          if fProject.Files.TryGetValue(s+'index.md', out lPath) then begin
            ServeFile(aContext, lPath, lMarkdown);
            exit;
          end;
          if fProject.Files.TryGetValue(s.Substring(0, s.Length-1) + '.md', out lPath) and not lPath.IncludeFile then begin
            ServeFile(aContext, lPath, lMarkdown);
            exit;
          end;
        end;
        if fProject.Files.ContainsKey(s+'.md') then begin
          aContext.Response.Redirect(s +'/');
          aContext.Response.Close;
          exit;
        end;


        if TrySendOtherFile(aContext, s) then
          exit;
        var lThemeResource := s.Replace('/', System.IO.Path.DirectorySeparatorChar);
        if fProject.ThemeResources.Contains(lThemeResource) then begin
          SendStream(aContext, fProject.OpenThemeResource(lThemeResource), s);
          exit;
        end;
        SendError(aContext, 404, 'Not Found', 'Could not find that file');
      end;
    end;
    else
      SendError(aContext, 403, 'Forbidden', 'Only GET and HEAD are allowed');
  end;
end;

method HttpWorker.TrySendOtherFile(aContext: HttpListenerContext; aPath: String): Boolean;
begin
  if fProject.OtherFilesDict.Contains(aPath) then begin
    SendFile(aContext, System.IO.Path.Combine(fProject.ProjectPath, aPath));
    exit true;
  end;

  var lParts := aPath.Split(['/'], StringSplitOptions.RemoveEmptyEntries);
  if (length(lParts) >= 3) and lParts.Last.Contains('.') then begin
    var lCandidateParts := lParts.Take(length(lParts)-2).Concat([lParts.Last]).ToArray;
    var lCandidate := String.Join('/', lCandidateParts);
    if fProject.OtherFilesDict.Contains(lCandidate) then begin
      SendFile(aContext, System.IO.Path.Combine(fProject.ProjectPath, lCandidate));
      exit true;
    end;
  end;
end;

method HttpWorker.SendError(aCtx: HttpListenerContext; aCode: Integer; aReason: String; aBody: String);
begin
  try
    aCtx.Response.StatusCode := aCode;
    aCtx.Response.StatusDescription := aReason;
    aCtx.Response.ContentType := 'text/html';

    WriteString(aCtx, String.Format("<html>
  <head>
    <title>{0} {1}</title>
  </head>
  <body>
    <h1>{0} {1}</h1>
    {2}
  </body>
  </html>", aCode, aReason, aBody));
  except
  end;
  aCtx.Response.OutputStream.Close;
end;

method HttpWorker.WriteString(aCtx: HttpListenerContext; s: String);
begin
  var lBytes := Encoding.UTF8.GetBytes(s);
  aCtx.Response.OutputStream.Write(lBytes, 0, lBytes.Length);
end;

method HttpWorker.SendFile(aCtx: HttpListenerContext; aFileName: String);
begin
  try
    SendStream(aCtx, System.IO.File.OpenRead(aFileName), aFileName);
  except
    on e: Exception do begin
      try
        SendError(aCtx, 500, 'Internal Error', e.Message);
      except
        //
      end;
    end;
  end;
end;

method HttpWorker.SendStream(aCtx: HttpListenerContext; aStream: System.IO.Stream; aFileName: String);
begin
  try
    using fs := aStream do begin
      if not assigned(fs) then begin
        SendError(aCtx, 404, 'Not Found', 'Could not find that file');
        exit;
      end;
      aCtx.Response.ContentType :=  case System.IO.Path.GetExtension(aFileName) of
        '.html': 'text/html';
        '.md': 'text/markdown; charset=utf-8';
        '.txt': 'text/plain; charset=utf-8';
        '.js': 'text/javascript';
        '.css': 'text/css';
        '.png': 'image/png';
        '.jpg', '.jpeg': 'image/jpeg';
        '.gif': '.gif';
        '.ico': 'image/x-icon';
      else
        'application/octet-stream';
      end;
      aCtx.Response.ContentLength64 := fs.Length;
      fs.CopyTo(aCtx.Response.OutputStream);

      aCtx.Response.Close;
    end;
  except
    on e: Exception do begin
      try
        SendError(aCtx, 500, 'Internal Error', e.Message);
      except
        //
      end;
    end;
  end;
end;

class method HttpWorker.PrefersMarkdown(aAccept: String): Boolean;
begin
  var lMarkdown := -1.0;
  var lHtml := -1.0;
  var lText := -1.0;
  var lAny := -1.0;
  for each lRange in coalesce(aAccept, '').Split(',') do begin
    var lMedia: System.Net.Http.Headers.MediaTypeWithQualityHeaderValue;
    if not System.Net.Http.Headers.MediaTypeWithQualityHeaderValue.TryParse(lRange.Trim, out lMedia) then
      continue;
    var lQuality := coalesce(lMedia.Quality, 1.0);
    case lMedia.MediaType.ToLowerInvariant of
      'text/markdown': lMarkdown := Math.Max(lMarkdown, lQuality);
      'text/html': lHtml := Math.Max(lHtml, lQuality);
      'text/*': lText := Math.Max(lText, lQuality);
      '*/*': lAny := Math.Max(lAny, lQuality);
    end;
  end;
  if lHtml >= 0 then
    exit (lMarkdown > 0) and (lMarkdown > lHtml);
  result := (lMarkdown > 0) and (lMarkdown >= (if lText >= 0 then lText else lAny));
end;

method HttpWorker.ServeFile(aContext: HttpListenerContext; aFile: ProjectFile; aMarkdown: Boolean);
begin
  try
    fProject.Logger.Debug('Serving file: '+aFile.FullFN+'; Last build date: '+aFile.BuildDate);
    fProject.BuildIfNeeded(aFile);
    if not fProject.Files.ContainsKey(aFile.RelativeFN.Replace('\','/')) then begin
      SendError(aContext, 404, 'Not Found', 'Not Found');
      exit;
    end;

    var lTarget := System.IO.Path.Combine(fProject.ProjectPath, fProject.Output, aFile.TargetFN);
    var lNegotiated := not aMarkdown and not aFile.IncludeFile and not aFile.Hidden;
    if lNegotiated then
      aContext.Response.Headers['Vary'] := 'Accept';
    if aMarkdown or (lNegotiated and PrefersMarkdown(aContext.Request.Accept)) then begin
      if aFile.IncludeFile or aFile.Hidden then begin
        SendError(aContext, 404, 'Not Found', 'Not Found');
        exit;
      end;
      lTarget := System.IO.Path.ChangeExtension(lTarget, '.md');
      var lRequestURL: Uri;
      if Uri.TryCreate('http://'+aContext.Request.Url.Authority+aContext.Request.Url.AbsolutePath, UriKind.Absolute, out lRequestURL) then
        aContext.Response.Headers['Link'] := '<'+new Uri(lRequestURL, './').AbsoluteUri+'>; rel="canonical"';
      if aMarkdown then
        aContext.Response.Headers['X-Robots-Tag'] := 'noindex';
    end;
    SendFile(aContext, lTarget);
    exit;
  except
    on e: Exception do begin
      SendError(aContext, 500, 'Internal Error', 'Error generating file: '+e.Message);
      exit;
    end;
  end;
end;

method HttpWorker.Editor(aContext: HttpListenerContext; aPath: String): Boolean;
begin
  try
    if aPath = '__new' then begin
      var lFile := aContext.Request.QueryString['path'];
      var lerr := System.IO.Path.Combine(self.fProject.ProjectPath, lFile.Replace('/',System.IO.Path.DirectorySeparatorChar));
      if not System.IO.File.Exists(lerr) then begin
        System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(lerr));
        System.IO.File.WriteAllText(System.IO.Path.Combine(self.fProject.ProjectPath, lFile.Replace('/',System.IO.Path.DirectorySeparatorChar)), '---'#13#10'title: '+aContext.Request.QueryString['title']+#13#10'---'#13#10);
      end;
        try
          aContext.Response.StatusCode := 302;
          aContext.Response.StatusDescription := 'moved temporarily';
          aContext.Response.Headers['Location'] := '/__edit/editor.html?path='+System.Uri.EscapeDataString(lFile);
          aContext.Response.ContentType := 'text/html';

          WriteString(aContext, String.Format("<html />"));
        except
        end;
        aContext.Response.OutputStream.Close;
      exit true;
    end;
    if aPath = '__load' then begin
      var lFile := aContext.Request.QueryString['path'];
      var pf: ProjectFile;
      if not fProject.Files.TryGetValue(lFile, out pf) then begin
        SendError(aContext, 404, 'Not Found', 'File not found!');
        exit true;
      end;
      SendFile(aContext, pf.FullFN);
      exit true;
    end;
    if aPath = '__save' then begin
      var lFile := aContext.Request.QueryString['path'];
      var pf: ProjectFile;
      if not fProject.Files.TryGetValue(lFile, out pf) then begin
        SendError(aContext, 404, 'Not Found', 'File not found!');
        exit true;
      end;
      var fs := new RemObjects.Elements.RTL.MemoryStream;
      var lTask := Task.Run(-> aContext.Request.InputStream.CopyTo(fs)).GetAwaiter;
      lTask.OnCompleted(-> begin
        try
          lTask.GetResult;
          fs.Position := 0;
          System.IO.File.WriteAllBytes(pf.FullFN, fs.ToArray);
          SendError(aContext, 200, 'Ok', '');
        except
          on e: Exception do begin
            SendError(aContext, 500, 'Internal Error', e.Message);
          end;
        end;
        end);
      exit true;
    end;
    if aPath = '__create' then begin
      var lFile := aContext.Request.QueryString['file'];
      var lFolder := aContext.Request.QueryString['folder'];
      if length(lFile) > 0 then begin
        lFile := lFile.Trim('/');
        if lFile.EndsWith(".md") then
          lFile := lFile.Substring(length(lFile)-3);
        lFile := System.IO.Path.Combine(fProject.ProjectPath, lFile.Replace("/", System.IO.Path.DirectorySeparatorChar))+".md";
        System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(lFile));
        System.IO.File.WriteAllText(lFile, "---"#13#10"title: "+System.IO.Path.GetFileNameWithoutExtension(lFile)+#13#10"---"#13#10);
        SendError(aContext, 200, $'created file "{lFile}""', $'created file "{lFile}"');
      end;
      if length(lFolder) > 0 then begin
        lFolder := lFolder.Trim('/');
        if lFolder.EndsWith(".md") then
          lFolder := lFolder.Substring(length(lFolder)-3);
        lFolder := System.IO.Path.Combine(fProject.ProjectPath, lFolder.Replace("/", System.IO.Path.DirectorySeparatorChar));
        System.IO.Directory.CreateDirectory(lFolder);
        System.IO.File.WriteAllText(System.IO.Path.Combine(lFolder, "index.md"), "---"#13#10"title: "+System.IO.Path.GetFileName(lFolder)+#13#10"---"#13#10);
        SendError(aContext, 200, $'created folder "{lFolder}"', $'created folder "{lFolder}"');
      end;
    end;
    var tp := System.IO.Path.GetFullPath(System.IO.Path.Combine(Project.StandardThemePath.Replace('/', System.IO.Path.DirectorySeparatorChar), 'editor'));

    var nf :=System.IO. Path.Combine(tp, aPath.Replace('/', System.IO.Path.DirectorySeparatorChar));
    if System.IO. Path.GetFullPath(nf).StartsWith(tp) and System.IO.File.Exists(nf) then begin
      SendFile(aContext, nf);
      exit true;
    end;
  except
    exit false;
  end;
end;

method HttpWorker.StartUpdateCheck(aContext: HttpListenerContext);
begin
  var lPath := aContext.Request.QueryString['path'];
  var lSince: Int64;
  var lData: ProjectFile;
  Int64.TryParse(aContext.Request.QueryString['since'], out lSince);
  var lRequest := new WaitingRequest;
  try
    locking fProject do begin
      if not fProject.Files.TryGetValue(lPath, out lData) then begin
        SendError(aContext, 404, 'Not Found', 'Not Found');
        exit;
      end;
      fProject.InvalidateIncludedFiles(lData);
      aContext.Response.ContentType := 'text/plain';
      aContext.Response.Headers['Cache-Control'] := 'no-store';
      if lData.UpdateDate.Ticks > lSince then begin
        WriteString(aContext, 'UPDATED');
        aContext.Response.Close;
        exit;
      end;
      locking fWaitingRequests do begin
        var lWork: LinkedList<WaitingRequest>;
        if not fWaitingRequests.TryGetValue(lPath, out lWork) then begin
          lWork := new LinkedList<WaitingRequest>;
          fWaitingRequests.Add(lPath, lWork);
        end;
        lWork.AddLast(lRequest);
      end;
    end;

    // Internet Pack sends its buffered response when Run returns.
    // Wait outside the project lock so edits and page requests can proceed.
    var lUpdated := lRequest.Completed.Wait(60000);
    locking fWaitingRequests do begin
      var lWork: LinkedList<WaitingRequest>;
      if fWaitingRequests.TryGetValue(lPath, out lWork) then begin
        lWork.Remove(lRequest);
        if lWork.Count = 0 then
          fWaitingRequests.Remove(lPath);
      end;
    end;
    WriteString(aContext, if lUpdated then 'UPDATED' else 'NOT UPDATED');
    aContext.Response.Close;
  finally
    lRequest.Completed.Dispose;
  end;
end;

method HttpWorker.FileUpdated(s: String);
begin
  locking fProject do begin
    var pf: ProjectFile;
    if fProject.Files.TryGetValue(s, out pf) then
      fProject.BackgroundGenerate(pf);
  end;
  locking fWaitingRequests do begin
    var lWork: LinkedList<WaitingRequest>;
    if not fWaitingRequests.TryGetValue(s, out lWork) then
      exit;
    fWaitingRequests.Remove(s);
    for each lRequest in lWork do
      lRequest.Completed.Set;
  end;
end;

method HttpWorker.SendHtml(aCtx: HttpListenerContext; s: String);
begin
  try
    aCtx.Response.StatusCode := 200;
    aCtx.Response.StatusDescription := 'OK';
    aCtx.Response.ContentType := 'text/html';

    WriteString(aCtx, s);
  except
  end;
  aCtx.Response.OutputStream.Close;
end;

method HttpWorker.RefreshWaiting(o: Object);
begin
  if fInTimer then exit;
  fInTimer := true;
  var lFiles: List<String>;
  locking fWaitingRequests do begin
    lFiles := fWaitingRequests.Keys.ToList;
  end;

  if lFiles.Count > 0 then begin
    for each el in lFiles do begin
      locking fProject do begin
        var pf: ProjectFile;
        if not fProject.Files.TryGetValue(el, out pf) then continue;
        try
          fProject.InvalidateIncludedFiles(pf);
          var date := System.IO.File.GetLastWriteTimeUtc(pf.FullFN);
          if pf.LoadDate < date then
            FileUpdated(el);
        except
        end;
      end;
    end;
  end;
  fInTimer := false;
end;

end.