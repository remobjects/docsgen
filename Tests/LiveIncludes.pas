namespace DocsGen.Tests;

uses
  DocsGen,
  System.IO,
  System.Collections.Generic,
  RemObjects.Elements.EUnit;

type
  LiveIncludes = public class(Test)
  private

    method WithProject(aTest: Action<Project, String>);
    begin
      var lRoot := Path.Combine(Path.GetTempPath, 'DocsGenLive-'+Guid.NewGuid.ToString);
      Directory.CreateDirectory(Path.Combine(lRoot, 'Section'));
      Directory.CreateDirectory(Path.Combine(lRoot, '_includes'));
      try
        File.WriteAllText(Path.Combine(lRoot, '_config'), 'title: Live test'+#10);
        File.WriteAllText(Path.Combine(lRoot, 'index.md'), '---'+#10+'title: Home'+#10+'---'+#10+'{% include /_includes/outer.md %}');
        File.WriteAllText(Path.Combine(lRoot, 'Section', 'Page.md'), '---'+#10+'title: Page'+#10+'---'+#10+'{% include ../_includes/outer.md %}');
        File.WriteAllText(Path.Combine(lRoot, 'Unrelated.md'), '---'+#10+'title: Unrelated'+#10+'---'+#10+'Unaffected');
        File.WriteAllText(Path.Combine(lRoot, '_includes', 'outer.md'), '{% include /_includes/inner.html %}');
        WriteInclude(lRoot, 'ORIGINAL', 0);
        var lProject := new Project(new ConsoleLogger, lRoot, new Dictionary<String, String>);
        lProject.Build;
        aTest(lProject, lRoot);
      finally
        Directory.Delete(lRoot, true);
      end;
    end;

    method WriteInclude(aRoot, aText: String; aSeconds: Integer);
    begin
      var lPath := Path.Combine(aRoot, '_includes', 'inner.html');
      File.WriteAllText(lPath, aText);
      File.SetLastWriteTimeUtc(lPath, new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(aSeconds));
    end;

    method Html(aProject: Project; aRoot, aPage: String): String;
    begin
      result := File.ReadAllText(Path.Combine(aRoot, aProject.Output, aProject.Files[aPage].TargetFN));
    end;

  public

    method PerPageMarkdown;
    begin
      WithProject((p, root) -> begin
        WriteInclude(root, '[Page](Section/Page?q=1#part) [Else](https://example.org/) '+#10+
          '`[code](Section/Page)`'+#10+'~~~'+#10+'[code](Section/Page)'+#10+'~~~', 1);
        p.Refresh;
        var lWorker := new HttpWorker(p);
        var lRequest := new HttpListenerRequest(HttpMethod := 'GET',
          Url := new HttpUrl(AbsolutePath := '/index.md', Authority := 'localhost:4100'));
        var lContext := new HttpListenerContext(lRequest);
        lWorker.Run(lContext);
        Assert.AreEqual(200, lContext.Response.StatusCode);
        Assert.AreEqual('text/markdown; charset=utf-8', lContext.Response.ContentType);
        Assert.AreEqual('noindex', lContext.Response.Headers['X-Robots-Tag']);
        Assert.AreEqual('<http://localhost:4100/>; rel="canonical"', lContext.Response.Headers['Link']);
        var lBody := System.Text.Encoding.UTF8.GetString(lContext.Response.OutputStream.ToArray);
        Assert.IsTrue(lBody.Contains('[Page](Section/Page/index.md?q=1#part)'));
        Assert.IsTrue(lBody.Contains('[Else](https://example.org/)'));
        Assert.IsTrue(lBody.Contains('`[code](Section/Page)`'));
        Assert.IsTrue(lBody.Contains('~~~'+#10+'[code](Section/Page)'+#10+'~~~'));
        Assert.IsTrue(Html(p, root, 'index.md').Contains('type="text/markdown" href="index.md"'));
        lRequest.Url.AbsolutePath := '/Section/Page/index.md';
        lContext := new HttpListenerContext(lRequest);
        lWorker.Run(lContext);
        Assert.AreEqual(200, lContext.Response.StatusCode);
        Assert.IsTrue(System.Text.Encoding.UTF8.GetString(lContext.Response.OutputStream.ToArray).StartsWith('# Page'));
      end);
    end;

    method NegotiatePageFormat;
    begin
      WithProject((p, root) -> begin
        var lWorker := new HttpWorker(p);
        for each lPath in ['/Section/Page/', '/Section/Page/index.html'] do
          for each lAccept in ['', '*/*', 'text/html, */*', 'text/markdown;q=0', 'text/markdown, text/html',
                              'text/markdown;q=0.3, text/html;q=0.9', 'text/markdown', 'text/markdown, */*',
                              'text/html;q=0.2, text/markdown;q=0.8'] index i do begin
            var lRequest := new HttpListenerRequest(HttpMethod := 'GET', Accept := lAccept,
              Url := new HttpUrl(AbsolutePath := lPath, Authority := 'localhost'));
            var lContext := new HttpListenerContext(lRequest);
            lWorker.Run(lContext);
            Assert.AreEqual(200, lContext.Response.StatusCode);
            Assert.AreEqual('Accept', lContext.Response.Headers['Vary']);
            Assert.AreEqual(0, length(lContext.Response.Headers['X-Robots-Tag']));
            Assert.AreEqual(i >= 6, lContext.Response.ContentType.StartsWith('text/markdown'));
          end;
      end);
    end;

    method PerPageMarkdownWithoutTitle;
    begin
      WithProject((p, root) -> begin
        File.WriteAllText(Path.Combine(root, 'Section', 'Untitled.md'), '## Settings'+#10+'Body');
        p.Refresh;
        p.BuildIfNeeded(p.Files['Section/Untitled.md']);
        var lMarkdown := File.ReadAllText(Path.Combine(root, p.Output, 'Section/Untitled/index.md'));
        Assert.IsTrue(lMarkdown.StartsWith('# Section/Untitled.md'));
        Assert.IsTrue(lMarkdown.Contains('## Settings'));
      end);
    end;

    method NestedSharedIncludesRefreshOnlyConsumers;
    begin
      WithProject((p, root) -> begin
        var lHome := p.Files['index.md'];
        var lPage := p.Files['Section/Page.md'];
        var lOther := p.Files['Unrelated.md'];
        var lSourceDate := lHome.LoadDate;
        var lRevision := lHome.UpdateDate;
        var lOtherBuild := lOther.BuildDate;
        var lUpdates := new List<String>;
        p.FileUpdated += (name, url) -> lUpdates.Add(name);
        WriteInclude(root, 'CHANGED', 1);
        p.Refresh;
        Assert.IsTrue(lUpdates.Contains('index.md'));
        Assert.IsTrue(lUpdates.Contains('Section/Page.md'));
        Assert.IsFalse(lUpdates.Contains('Unrelated.md'));
        Assert.IsTrue(lHome.UpdateDate > lRevision);
        Assert.AreEqual(lSourceDate, lHome.LoadDate);
        p.BuildIfNeeded(lHome);
        p.BuildIfNeeded(lPage);
        p.BuildIfNeeded(lOther);
        Assert.IsTrue(Html(p, root, 'index.md').Contains('CHANGED'));
        Assert.IsTrue(Html(p, root, 'Section/Page.md').Contains('CHANGED'));
        Assert.AreEqual(lOtherBuild, lOther.BuildDate);
        lUpdates.Clear;
        p.Refresh;
        Assert.AreEqual(0, lUpdates.Count);
      end);
    end;

    method RequestDetectsIncludeChangeWithoutWatcher;
    begin
      WithProject((p, root) -> begin
        WriteInclude(root, 'ON REQUEST', 1);
        p.BuildIfNeeded(p.Files['index.md']);
        Assert.IsTrue(Html(p, root, 'index.md').Contains('ON REQUEST'));
      end);
    end;

    method DeletedAndRecreatedIncludesDoNotServeCachedText;
    begin
      WithProject((p, root) -> begin
        File.Delete(Path.Combine(root, '_includes', 'inner.html'));
        p.Refresh;
        p.BuildIfNeeded(p.Files['index.md']);
        Assert.IsFalse(Html(p, root, 'index.md').Contains('ORIGINAL'));
        WriteInclude(root, 'RESTORED', -1);
        p.Refresh;
        p.BuildIfNeeded(p.Files['index.md']);
        Assert.IsTrue(Html(p, root, 'index.md').Contains('RESTORED'));
      end);
    end;

    method OlderTimestampAndEmptyIncludeAreValidChanges;
    begin
      WithProject((p, root) -> begin
        WriteInclude(root, 'OLDER', -1);
        p.Refresh;
        p.BuildIfNeeded(p.Files['index.md']);
        Assert.IsTrue(Html(p, root, 'index.md').Contains('OLDER'));
        WriteInclude(root, '', -2);
        p.Refresh;
        p.BuildIfNeeded(p.Files['index.md']);
        Assert.IsFalse(Html(p, root, 'index.md').Contains('OLDER'));
        Assert.IsFalse(p.Logger.HasErrors);
      end);
    end;

    method UpdateCheckWaitsForChangeAndReturnsPlainText;
    begin
      WithProject((p, root) -> begin
        File.AppendAllText(Path.Combine(root, '_config'), 'edit: true'+#10);
        p.Settings['edit'] := 'true';
        p.BackgroundGenerate;
        var lWorker := new HttpWorker(p);
        var lSince := p.Files['index.md'].UpdateDate.Ticks;
        var lRequest := new HttpListenerRequest(
          Url := new HttpUrl(AbsolutePath := '/__updatecheck'),
          HttpMethod := 'GET',
          QueryString := new HttpQueryString('?path=index.md&since='+lSince));
        var lContext := new HttpListenerContext(lRequest);
        var lPoll := System.Threading.Tasks.Task.Run(-> lWorker.Run(lContext));
        Assert.IsFalse(lPoll.Wait(100), 'Buffered request must remain open while waiting');
        locking p do begin
          WriteInclude(root, 'NOTIFIED', 1);
          p.Refresh;
        end;
        Assert.IsTrue(lPoll.Wait(5000), 'Include edit must release the pending request');
        Assert.AreEqual('UPDATED', System.Text.Encoding.UTF8.GetString(lContext.Response.OutputStream.ToArray));
        var lLate := new HttpListenerContext(lRequest);
        lWorker.Run(lLate);
        Assert.AreEqual('UPDATED', System.Text.Encoding.UTF8.GetString(lLate.Response.OutputStream.ToArray));
        locking p do
          p.BuildIfNeeded(p.Files['index.md']);
      end);
    end;

    method RemovedIncludeStopsInvalidatingPage;
    begin
      WithProject((p, root) -> begin
        File.WriteAllText(Path.Combine(root, 'index.md'), '---'+#10+'title: Home'+#10+'---'+#10+'Independent');
        File.SetLastWriteTimeUtc(Path.Combine(root, 'index.md'), p.Files['index.md'].LoadDate.AddSeconds(1));
        p.Refresh;
        p.BuildIfNeeded(p.Files['index.md']);
        var lUpdates := new List<String>;
        p.FileUpdated += (name, url) -> lUpdates.Add(name);
        WriteInclude(root, 'CHANGED', 1);
        p.Refresh;
        Assert.IsFalse(lUpdates.Contains('index.md'));
        Assert.IsTrue(lUpdates.Contains('Section/Page.md'));
      end);
    end;

  end;

  Program = public static class
  public

    method Main: Integer;
    begin
      var lResult := Runner.RunTests(Discovery.DiscoverTests) withListener(Runner.DefaultListener);
      result := if lResult.State = TestState.Succeeded then 0 else 1;
    end;

  end;

end.
