namespace DocsGen.Tests;

uses
  DocsGen,
  System.IO,
  System.Linq,
  System.Collections.Generic,
  RemObjects.Elements.EUnit;

type
  NavigationFiltering = public class(Test)
  private

    method WritePage(aRoot, aName, aHeader, aBody: String);
    begin
      var lPath := Path.Combine(aRoot, aName);
      Directory.CreateDirectory(Path.GetDirectoryName(lPath));
      File.WriteAllText(lPath, '---'+#10+'title: '+Path.GetFileNameWithoutExtension(aName)+#10+aHeader+'---'+#10+aBody);
    end;

    method WithProject(aTest: Action<Project, String>; aFullFilename: Boolean := false);
    begin
      var lRoot := Path.Combine(Path.GetTempPath, 'DocsGenNavigation-'+Guid.NewGuid.ToString);
      Directory.CreateDirectory(lRoot);
      try
        File.WriteAllText(Path.Combine(lRoot, '_config'), 'title: Navigation'+#10+'generatesearch: true'+#10+'fullfilename: '+aFullFilename.ToString.ToLowerInvariant+#10);
        WritePage(lRoot, 'index.md', 'index: Brain/index.md'+#10+'index: Campfire/index.md'+#10+'index: Elements/index.md'+#10+'index: GitBrowser/index.md'+#10, 'Home '+String.Join(' ', Enumerable.Range(0, 80).Select(i -> 'keyword'+i)));
        for each lProduct in ['Brain', 'Campfire', 'Elements', 'GitBrowser'] do
          WritePage(lRoot, lProduct+'/index.md', 'mount: ../Shared/Accounts/ : '+lProduct.ToLowerInvariant+#10, lProduct);
        WritePage(lRoot, 'Shared/Accounts/index.md',
          'index: Common.md'+#10+
          'index: GitLab.md Custom GitLab ? !brain'+#10+
          'index: Media.md ? campfire, x'+#10+
          'index: Publishing.md Publish ? elements,campfire'+#10+
          'index: Mixed.md ? brain,!campfire'+#10,
          '{% child_pages "General" %}'+#10+'{% child_pages "Media" %}'+#10+'{% child_pages "Publishing" %}');
        WritePage(lRoot, 'Shared/Accounts/Common.md', 'nav-group: General'+#10+'nav-note: (Example note)'+#10, 'COMMON_BODY');
        WritePage(lRoot, 'Shared/Accounts/GitLab.md', 'nav-group: General'+#10, 'GITLAB_BODY');
        WritePage(lRoot, 'Shared/Accounts/Media.md', 'nav-group: Media'+#10, 'MEDIA_BODY');
        WritePage(lRoot, 'Shared/Accounts/Publishing.md', 'nav-group: Publishing'+#10, 'PUBLISHING_BODY');
        WritePage(lRoot, 'Shared/Accounts/Mixed.md', 'nav-group: General'+#10, 'MIXED_BODY');
        var lProject := new Project(new ConsoleLogger, lRoot, new Dictionary<String, String>);
        lProject.Build;
        aTest(lProject, lRoot);
      finally
        Directory.Delete(lRoot, true);
      end;
    end;

    method Html(aProject: Project; aRoot, aPage: String): String;
    begin
      result := File.ReadAllText(Path.Combine(aRoot, aProject.Output, aProject.Files[aPage].TargetFN));
    end;

    method Change(aProject: Project; aRoot, aPage, aText: String);
    begin
      File.WriteAllText(Path.Combine(aRoot, aPage), aText);
      File.SetLastWriteTimeUtc(Path.Combine(aRoot, aPage), aProject.Files[aPage].LoadDate.AddSeconds(1));
      aProject.Refresh;
    end;

  public

    method ProductCopiesFilterPagesAndPreserveLabels;
    begin
      WithProject((p, root) -> begin
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/GitLab.md'));
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/Media.md'));
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/Publishing.md'));
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/Common.md'));
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/Mixed.md'));
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/GitLab.md'));
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Media.md'));
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Publishing.md'));
        Assert.IsFalse(p.Files.ContainsKey('Campfire/Accounts/Mixed.md'));
        Assert.IsTrue(p.Files.ContainsKey('Elements/Accounts/Publishing.md'));
        Assert.IsFalse(p.Files.ContainsKey('GitBrowser/Accounts/Publishing.md'));
        var lChildren := p.Files['Elements/Accounts/index.md'].Toc.children;
        Assert.AreEqual('Custom GitLab', lChildren.First(c -> c.File.RelativeFN.EndsWith('GitLab.md')).title);
        Assert.AreEqual('Publish', lChildren.First(c -> c.File.RelativeFN.EndsWith('Publishing.md')).title);
        Assert.IsTrue(p.Files.ContainsKey('Shared/Accounts/Media.md'));
        Assert.IsFalse(p.Logger.HasErrors);
      end);
    end;

    method GeneratedGroupsMatchSidebarAndOmitEmptyGroups;
    begin
      WithProject((p, root) -> begin
        var lBrain := Html(p, root, 'Brain/Accounts/index.md');
        var lCampfire := Html(p, root, 'Campfire/Accounts/index.md');
        Assert.IsTrue(lBrain.Contains('<h3 id="general">General</h3>'));
        Assert.IsFalse(lBrain.Contains('<h3 id="media">'));
        Assert.IsFalse(lBrain.Contains('<h3 id="publishing">'));
        Assert.IsFalse(lBrain.Contains('Custom GitLab'));
        Assert.IsTrue(lCampfire.Contains('<h3 id="media">Media</h3>'));
        Assert.IsTrue(lCampfire.Contains('Custom GitLab'));
        Assert.IsFalse(lCampfire.Contains('? campfire'));
        Assert.IsFalse(lBrain.Contains('{% child_pages'));
      end);
    end;

    method ExcludedMountedURLsDoNotLeakIntoOutputOrExports;
    begin
      WithProject((p, root) -> begin
        Assert.IsFalse(File.Exists(Path.Combine(root, p.Output, 'Brain/Accounts/Media/index.html')));
        var lSearch := File.ReadAllText(Path.Combine(root, p.Output, 'js/searchindex.js'));
        Assert.IsFalse(lSearch.Contains('/Brain/Accounts/Media/'));
        Assert.IsTrue(lSearch.Contains('/Campfire/Accounts/Media/'));
        var lExport := Path.Combine(root, p.Output, 'export.md');
        p.BuildMarkdown(lExport, 'https://example.test/');
        var lMarkdown := File.ReadAllText(lExport);
        Assert.IsFalse(lMarkdown.Contains('https://example.test/Brain/Accounts/Media/'));
        Assert.IsTrue(lMarkdown.Contains('https://example.test/Campfire/Accounts/Media/'));
      end);
    end;

    method EmptyFlagsAndCaseInsensitiveTerms;
    begin
      WithProject((p, root) -> begin
        Change(p, root, 'Brain/index.md', '---'+#10+'title: Brain'+#10+'mount: ../Shared/Accounts/'+#10+'---'+#10);
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/GitLab.md'));
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/Publishing.md'));
        Change(p, root, 'Brain/index.md', '---'+#10+'title: Brain'+#10+'mount: ../Shared/Accounts/ :  CaMpFiRe, X '+#10+'---'+#10);
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/Media.md'));
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/Publishing.md'));
      end);
    end;

    method NestedConditionalMountAddsFlagsWithoutLeaking;
    begin
      WithProject((p, root) -> begin
        WritePage(root, 'Shared/Extra/index.md', 'index: Child.md ? campfire'+#10+'index: Added.md ? x'+#10, 'Extra');
        WritePage(root, 'Shared/Extra/Child.md', '', 'Inherited');
        WritePage(root, 'Shared/Extra/Added.md', '', 'Added');
        var lPath := Path.Combine(root, 'Shared/Accounts/index.md');
        var lText := File.ReadAllText(lPath).Replace('index: Common.md', 'mount: ../Extra/ as Extra/ : x ? campfire'+#10+'index: Common.md');
        Change(p, root, 'Shared/Accounts/index.md', lText);
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Extra/Child.md'));
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Extra/Added.md'));
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/Extra/index.md'));
        Assert.IsFalse(p.Files['Brain/Accounts/index.md'].NavigationFlags.Contains('x'));
        Assert.IsTrue(p.Files['Campfire/Accounts/Extra/index.md'].NavigationFlags.Contains('campfire'));
        p.Refresh;
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Extra/Child.md'));
        Assert.IsFalse(p.Files.ContainsKey('Brain/Accounts/Extra/Child.md'));
        Assert.AreEqual('Shared/Extra/Child.md', p.Files['Campfire/Accounts/Extra/Child.md'].MountedFrom);
      end);
    end;

    method LiveFlagAndPredicateChangesRemoveStalePagesAndNotify;
    begin
      WithProject((p, root) -> begin
        var lOldMedia := p.Files['Campfire/Accounts/Media.md'];
        var lOldDate := p.Files['Campfire/Accounts/index.md'].UpdateDate;
        var lUpdates := new List<String>;
        p.FileUpdated += (name, url) -> lUpdates.Add(name);
        Change(p, root, 'Campfire/index.md', '---'+#10+'title: Campfire'+#10+'mount: ../Shared/Accounts/ : brain'+#10+'---'+#10);
        Assert.IsFalse(p.Files.ContainsKey('Campfire/Accounts/Media.md'));
        Assert.IsFalse(File.Exists(Path.Combine(root, p.Output, 'Campfire/Accounts/Media/index.html')));
        p.BuildIfNeeded(lOldMedia);
        Assert.IsFalse(File.Exists(Path.Combine(root, p.Output, 'Campfire/Accounts/Media/index.html')));
        Assert.IsTrue(lUpdates.Contains('Campfire/Accounts/index.md'));
        Assert.IsTrue(p.Files['Campfire/Accounts/index.md'].UpdateDate > lOldDate);
        p.BuildIfNeeded(p.Files['Campfire/Accounts/index.md']);
        Assert.IsFalse(Html(p, root, 'Campfire/Accounts/index.md').Contains('<h3 id="media">'));
        var lPath := Path.Combine(root, 'Shared/Accounts/index.md');
        Change(p, root, 'Shared/Accounts/index.md', File.ReadAllText(lPath).Replace('Media.md ? campfire, x', 'Media.md ? brain'));
        Assert.IsTrue(p.Files.ContainsKey('Campfire/Accounts/Media.md'));
        Assert.IsTrue(p.Files.ContainsKey('Brain/Accounts/Media.md'));
      end);
    end;

    method WildcardsAnchorsHiddenEntriesAndSeparatorsKeepWorking;
    begin
      WithProject((p, root) -> begin
        var lPath := Path.Combine(root, 'Shared/Accounts/index.md');
        Change(p, root, 'Shared/Accounts/index.md', File.ReadAllText(lPath).Replace('index: Common.md',
          'index: Common.md#heading Heading Label ? brain'+#10+'index: !Media.md Hidden Label ? brain'+#10+'index: - ? brain'+#10+'index: Common*.md ? brain'));
        var lChildren := p.Files['Brain/Accounts/index.md'].Toc.children;
        Assert.IsTrue(lChildren.Any(c -> c.anchor = '#heading'));
        Assert.IsFalse(lChildren.Any(c -> c.title = 'Hidden Label'));
        Assert.IsFalse(p.Logger.HasErrors);
      end);
    end;

    method HiddenEntriesAndConditionalSeparatorsInEditMode;
    begin
      WithProject((p, root) -> begin
        File.AppendAllText(Path.Combine(root, '_config'), 'edit: true'+#10);
        var lPath := Path.Combine(root, 'Shared/Accounts/index.md');
        Change(p, root, 'Shared/Accounts/index.md', File.ReadAllText(lPath).Replace('index: Common.md',
          'index: Common.md'+#10+'index: - ? brain'+#10+'index: !Media.md Hidden Label ? brain'));
        var lChildren := p.Files['Brain/Accounts/index.md'].Toc.children;
        Assert.IsTrue(lChildren.First(c -> c.File.RelativeFN.EndsWith('Common.md')).seperatorafter);
        Assert.IsTrue(lChildren.Any(c -> c.title = 'Hidden Label'));
        Assert.IsFalse(p.Files['Elements/Accounts/index.md'].Toc.children.Any(c -> c.title = 'Hidden Label'));
        Assert.IsFalse(p.Logger.HasErrors);
      end);
    end;

    method FullFilenameListsHaveWorkingLinksAndRetainNotes;
    begin
      WithProject((p, root) -> begin
        var lHtml := Html(p, root, 'Brain/Accounts/index.md');
        Assert.IsTrue(lHtml.Contains('Common/index.html">Common</a> (Example note)'));
        Assert.IsFalse(lHtml.Contains('class="brokenlink"'));
        Assert.IsFalse(p.Logger.HasErrors);
      end, true);
    end;

    method AbsoluteIndexesKeepSharedSourceFlagsUnchanged;
    begin
      WithProject((p, root) -> begin
        var lPath := Path.Combine(root, 'Shared/Accounts/index.md');
        Change(p, root, 'Shared/Accounts/index.md', File.ReadAllText(lPath).Replace('index: Common.md', 'index: /Shared/Accounts/Common.md'));
        Assert.AreEqual(0, p.Files['Shared/Accounts/Common.md'].NavigationFlags.Count);
        Assert.IsTrue(p.Files['Brain/Accounts/Common.md'].NavigationFlags.Contains('brain'));
        Assert.IsFalse(p.Files['Campfire/Accounts/Common.md'].NavigationFlags.Contains('brain'));
        Assert.AreEqual(1, p.Files['Brain/Accounts/index.md'].Toc.children.Count(c -> c.File.FullFN = p.Files['Shared/Accounts/Common.md'].FullFN));
      end);
    end;

    method MalformedConditionsAndFlagsFailWithDiagnostic;
    begin
      WithProject((p, root) -> begin
        var lFailed := false;
        try
          Change(p, root, 'Brain/index.md', '---'+#10+'title: Brain'+#10+'mount: ../Shared/Accounts/ : brain,,campfire'+#10+'---'+#10);
        except
          on e: Exception do begin
            lFailed := e is System.ArgumentException;
          end;
        end;
        Assert.IsTrue(lFailed);
        Assert.IsTrue(p.Logger.HasErrors);
      end);
    end;

  end;

end.
