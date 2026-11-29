namespace DocsGen.Editor.Tests;
uses AppKit, Foundation, RemObjects.Elements.RTL, RemObjects.Elements.EUnit, RemObjects.Fire.CodeEditor, DocsGen.Editor;
type
  EditorTests = public class(Test)
  private
    method Fixture: String;
    begin
      result := ProjectFiles.Canonical(Path.Combine(Environment.TempFolder,'DocsGenEditorTests-'+Guid.NewGuid.ToString));
      Folder.Create(result);
      File.WriteText(Path.Combine(result,'index.md'),'---'+#10+'title: Test'+#10+'index: Old.md Custom title'+#10+'---'+#10+'[Old](Old/#anchor)'+#10);
      File.WriteText(Path.Combine(result,'Old.md'),'---'+#10+'title: Old'+#10+'---'+#10+'[Home](index.md)'+#10);
    end;
    method TypeCharacter(aBuffer: TextBuffer);
    begin
      aBuffer.Source.keyDown(NSEvent.keyEventWithType(NSEventType.KeyDown) location(CGPointMake(0,0)) modifierFlags(0) timestamp(0) windowNumber(0) context(nil) characters('x') charactersIgnoringModifiers('x') isARepeat(false) keyCode(7));
    end;
  public
    method SourceThemeFollowsWindowAppearance;
    begin
      var lWindow := new NSWindow withContentRect(CGRectMake(0,0,400,200)) styleMask(NSWindowStyleMask.Titled) backing(NSBackingStoreType.Buffered) defer(false);
      var lContent := new ProjectContentView withFrame(lWindow.contentView.bounds);
      lWindow.contentView := lContent;
      for each lName in [NSAppearanceNameAqua, NSAppearanceNameDarkAqua, NSAppearanceNameAqua] do begin
        lWindow.appearance := NSAppearance.appearanceNamed(lName);
        lWindow.displayIfNeeded;
        Assert.AreEqual(lName = NSAppearanceNameDarkAqua, FCECodeEditorSettings.sharedInstance.theme.isDark);
      end;
    end;
    method NativeFolderDocumentReadAndReopen;
    begin
      var lRoot := Fixture;
      try
        var lError: NSError;
        var lDocument := new ProjectDocument withContentsOfURL(NSURL.fileURLWithPath(lRoot)) ofType('DocsGen Project') error(var lError);
        Assert.IsNotNil(lDocument);
        Assert.IsNil(lError);
        Assert.AreEqual(lRoot,lDocument.Root);
        Assert.AreEqual(0,lDocument.windowControllers.count);
        var lBefore := ProjectWindow.ConstructionCount;
        lDocument.makeWindowControllers;
        lDocument.makeWindowControllers;
        Assert.AreEqual(lBefore+1,ProjectWindow.ConstructionCount);
        Assert.AreEqual(1,lDocument.windowControllers.count);
        Assert.AreEqual(lRoot,lDocument.Controller.ProjectRoot);
        lDocument.close;
      finally
        Folder.Delete(lRoot);
      end;
    end;

    method InvalidFolderDocumentReadReturnsError;
    begin
      var lRoot := Fixture;
      try
        var lInvalid := Path.Combine(lRoot,'NotDocumentation');
        Folder.Create(lInvalid);
        var lError: NSError;
        var lDocument := new ProjectDocument withContentsOfURL(NSURL.fileURLWithPath(lInvalid)) ofType('DocsGen Project') error(var lError);
        Assert.IsNil(lDocument);
        Assert.IsNotNil(lError);
      finally
        Folder.Delete(lRoot);
      end;
    end;

    method RenamePreservesCodeAndRewritesReferences;
    begin
      var lRoot := Fixture;
      try
        var lIndex := Path.Combine(lRoot,'index.md');
        File.WriteText(lIndex,File.ReadText(lIndex)+'`[example](Old/)`'+#10+'```md'+#10+'[example](Old/)'+#10+'```'+#10+'[ref]: Old/#section "title"'+#10);
        ProjectFiles.Move(lRoot,Path.Combine(lRoot,'Old.md'),Path.Combine(lRoot,'New.md'),'_site',false);
        var lResult := File.ReadText(lIndex);
        Assert.IsTrue(lResult.Contains('index: New.md Custom title'));
        Assert.IsTrue(lResult.Contains('[Old](New/#anchor)'));
        Assert.IsTrue(lResult.Contains('`[example](Old/)`'));
        Assert.IsTrue(lResult.Contains('```md'+#10+'[example](Old/)'));
        Assert.IsTrue(lResult.Contains('[ref]: New/#section "title"'));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method MovingRebasesLinksAndIndexesDestination;
    begin
      var lRoot := Fixture;
      try
        ProjectFiles.Create(lRoot,lRoot,'Section',true);
        ProjectFiles.Move(lRoot,Path.Combine(lRoot,'Old.md'),Path.Combine(lRoot,'Section','New.md'),'_site',false);
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Section','New.md')).Contains('[Home](../index.md)'));
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Section','index.md')).Contains('index: New.md'));
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'index.md')).Contains('index: Section/New.md Custom title'));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method CreatingIndexesAndWildcardCoverage;
    begin
      var lRoot := Fixture;
      try
        ProjectFiles.Create(lRoot,lRoot,'Section',true);
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Section','index.md')).Contains('title: Section'));
        ProjectFiles.Create(lRoot,Path.Combine(lRoot,'Section'),'Nested',true);
        Assert.IsTrue(Path.Combine(lRoot,'Section','Nested','index.md').FileExists);
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Section','index.md')).Contains('index: Nested/index.md'));
        ProjectFiles.Create(lRoot,Path.Combine(lRoot,'Section'),'Page.md',false);
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'index.md')).Contains('index: Section/index.md'));
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Section','index.md')).Contains('index: Page.md'));
        File.WriteText(Path.Combine(lRoot,'Section','index.md'),'---'+#10+'index: *.md'+#10+'---'+#10);
        ProjectFiles.Create(lRoot,Path.Combine(lRoot,'Section'),'Other.md',false);
        Assert.IsFalse(File.ReadText(Path.Combine(lRoot,'Section','index.md')).Contains('index: Other.md'));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method HiddenMountAndDeleteReferences;
    begin
      var lRoot := Fixture;
      try
        var lText := '---'+#13#10+'index: !Old.md#heading Label'+#13#10+'index-hidden: Old.md'+#13#10+'mount: Old.md as Alias.md'+#13#10+'index: -'+#13#10+'---'+#13#10+'[Old](Old.md)';
        var lOld := Path.Combine(lRoot,'Old.md');
        var lResult := ProjectFiles.RewriteText(lText,Path.Combine(lRoot,'index.md'),lRoot,lOld,Path.Combine(lRoot,'New.md'),false);
        Assert.IsTrue(lResult.Contains('index: !New.md#heading Label'));
        Assert.IsTrue(lResult.Contains('mount: New.md as Alias.md'));
        lResult := ProjectFiles.RewriteText(lText,Path.Combine(lRoot,'index.md'),lRoot,lOld,lOld,true);
        Assert.IsFalse(lResult.Contains('index-hidden:'));
        Assert.IsFalse(lResult.Contains('mount:'));
        Assert.IsTrue(lResult.Contains('[Old](Old.md)'));
        Assert.IsTrue(lResult.Contains('index: -'+#13#10));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method CollisionIsNonDestructive;
    begin
      var lRoot := Fixture;
      try
        var lIndex := File.ReadText(Path.Combine(lRoot,'index.md'));
        File.WriteText(Path.Combine(lRoot,'New.md'),'existing');
        var lRejected := false;
        try
          ProjectFiles.Move(lRoot,Path.Combine(lRoot,'Old.md'),Path.Combine(lRoot,'New.md'),'_site',false);
        except
          on e: Exception do lRejected := true;
        end;
        Assert.IsTrue(lRejected);
        Assert.AreEqual(lIndex,File.ReadText(Path.Combine(lRoot,'index.md')));
        Assert.AreEqual('existing',File.ReadText(Path.Combine(lRoot,'New.md')));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method FailedIndexUpdateRollsBackMove;
    begin
      var lRoot := Fixture;
      try
        var lOriginal := File.ReadText(Path.Combine(lRoot,'index.md'));
        Folder.Create(Path.Combine(lRoot,'Section'));
        Folder.Create(Path.Combine(lRoot,'Section','index.md'));
        var lRejected := false;
        try
          ProjectFiles.Move(lRoot,Path.Combine(lRoot,'Old.md'),Path.Combine(lRoot,'Section','New.md'),'_site',false);
        except
          on e: Exception do lRejected := true;
        end;
        Assert.IsTrue(lRejected);
        Assert.IsTrue(Path.Combine(lRoot,'Old.md').FileExists);
        Assert.IsFalse(Path.Combine(lRoot,'Section','New.md').FileExists);
        Assert.AreEqual(lOriginal,File.ReadText(Path.Combine(lRoot,'index.md')));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method ExclusiveCreationPreservesExistingFile;
    begin
      var lRoot := Fixture;
      try
        var lRejected := false;
        try
          DiskEdit.CreateExclusive(Path.Combine(lRoot,'Old.md'),'replacement');
        except
          on e: Exception do lRejected := true;
        end;
        Assert.IsTrue(lRejected);
        Assert.IsTrue(File.ReadText(Path.Combine(lRoot,'Old.md')).Contains('title: Old'));
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method RecentHistoryBuckets;
    begin
      var lNow := NSDate.timeIntervalSinceReferenceDate;
      Assert.AreEqual(0,RecentVisit.Bucket(lNow-30,lNow));
      Assert.AreEqual(1,RecentVisit.Bucket(lNow-120,lNow));
      Assert.AreEqual(2,RecentVisit.Bucket(lNow-1800,lNow));
      Assert.AreEqual(8,RecentVisit.Bucket(lNow-400*86400,lNow));
    end;
    method BufferPreservesEncodingAndLineEndings;
    begin
      var lRoot := Fixture;
      try
        var lPath := Path.Combine(lRoot,'Old.md');
        File.WriteText(lPath,#$FEFF+'first'+#13#10+'second',Encoding.UTF16LE,false);
        Assert.IsTrue((new DiskEdit(lPath)).BOM, "Detected original BOM");
        var lBuffer := new TextBuffer(lPath);
        try
          Assert.IsFalse(lBuffer.Dirty);
          TypeCharacter(lBuffer);
          Assert.IsTrue(lBuffer.Dirty);
          Assert.IsTrue(lBuffer.Save(false));
          var lSaved := File.ReadBytes(lPath);
          Assert.IsTrue(lSaved[0] = $FF, "Saved BOM first byte");
          Assert.IsTrue(lSaved[1] = $FE, "Saved BOM second byte");
          Assert.AreEqual('xfirst'+#13#10+'second',Encoding.UTF16LE.GetString(lSaved,2,length(lSaved)-2));
          var lBytes := File.ReadBytes(lPath);
          Assert.IsTrue(lBytes[0] = $ff);
          Assert.IsTrue(lBytes[1] = $fe);
        finally
          lBuffer.Dispose;
        end;
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method SpellcheckIgnoresBoundaryWhitespace;
    begin
      var original := '  First line'+#10+'Second line'+#10;
      Assert.IsNil(CorrectionComparison.proposedEdit(original, 'First line'+#13#10+'Second line'));
      Assert.IsNil(CorrectionComparison.proposedEdit(original, original));
      Assert.AreEqual('  First line'+#10+'Corrected line'+#10,
        CorrectionComparison.proposedEdit(original, 'First line'+#10+'Corrected line'));
    end;
    method SpellcheckWrapKeepsComparedParagraphsAligned;
    begin
      var lText := 'A paragraph with several words and an inline correction. ';
      for i: Integer := 1 to 3 do lText := lText+lText;
      var lFixed := lText+'One more sentence.';
      var lView := CorrectionComparison.create(CGRectMake(0,0,860,450), '/tmp/page.md',
        lText+#10+'Next paragraph', lFixed+#10+'Next paragraph');
      var lRows := lView.controller.alignedRows.Count;
      var lToggle := lView.viewWithTag(-3) as NSButton;
      Assert.IsNotNil(lToggle);
      Assert.IsTrue(lView.controller.visibleRows.Count > lRows);
      var lLeft := '';
      var lRight := '';
      for each row in lView.controller.visibleRows do begin
        if row.cells[0].sourceLineIndex = 0 then lLeft := lLeft+row.cells[0].text;
        if row.cells[1].sourceLineIndex = 0 then lRight := lRight+row.cells[1].text;
      end;
      Assert.AreEqual(lText,lLeft);
      Assert.AreEqual(lFixed,lRight);
      var lLast := lView.controller.visibleRows.Last;
      Assert.AreEqual('Next paragraph',lLast.cells[0].text);
      Assert.AreEqual('Next paragraph',lLast.cells[1].text);
      lToggle.performClick(nil);
      Assert.AreEqual(lRows,lView.controller.visibleRows.Count);
      (lView.viewWithTag(-3) as NSButton).performClick(nil);
      Assert.IsTrue(lView.controller.visibleRows.Count > lRows);
    end;
    method ReviewAppliesOnlyToMatchingPage;
    begin
      var lRoot := Fixture;
      try
        var lPath := Path.Combine(lRoot,'Old.md');
        var lBuffer := new TextBuffer(lPath);
        try
          var lOriginal := lBuffer.Source.text;
          var lCorrected := '# Corrected'+#10+'A complete sentence.'+#10;
          Assert.IsTrue(lBuffer.ApplyCorrection(lOriginal, lCorrected));
          Assert.AreEqual(lCorrected, lBuffer.Source.text);
          Assert.IsFalse(lBuffer.ApplyCorrection(lOriginal, 'stale proposal'));
          Assert.IsTrue(lBuffer.Save(false));
          File.WriteText(lPath, 'external edit');
          Assert.IsFalse(lBuffer.ApplyCorrection(lCorrected, 'stale proposal'));
          Assert.AreEqual('external edit', lBuffer.Source.text);
        finally
          lBuffer.Dispose;
        end;
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method FindDoesNotModifyText;
    begin
      var lRoot := Fixture;
      try
        var lBuffer := new TextBuffer(Path.Combine(lRoot,'Old.md'));
        try
          var lOriginal := lBuffer.Source.text;
          lBuffer.Find('Home');
          Assert.AreEqual(lOriginal,lBuffer.Source.text);
          Assert.IsFalse(lBuffer.Dirty);
          Assert.AreEqual('Home',lBuffer.Source.selectedString);
        finally
          lBuffer.Dispose;
        end;
      finally
        Folder.Delete(lRoot);
      end;
    end;
    method AtomicReplacementAndConflictPreserveBothVersions;
    begin
      var lRoot := Fixture;
      try
        var lPath := Path.Combine(lRoot,'Old.md');
        var lBuffer := new TextBuffer(lPath);
        try
          for each lText in ['external one','external two'] do begin
            (lText as NSString).writeToFile(lPath) atomically(true) encoding(NSStringEncoding.UTF8StringEncoding) error(nil);
            Assert.IsTrue(lBuffer.CheckDisk);
            Assert.AreEqual(lText,lBuffer.Source.text);
          end;
          TypeCharacter(lBuffer);
          File.WriteText(lPath,'external conflict');
          Assert.IsFalse(lBuffer.Save(false));
          Assert.IsTrue(lBuffer.Conflict);
          Assert.AreEqual('xexternal two',lBuffer.Source.text);
          Assert.AreEqual('external conflict',File.ReadText(lPath));
          File.Delete(lPath);
          Assert.IsFalse(lBuffer.Save(false));
          Assert.IsFalse(lPath.FileExists);
        finally
          lBuffer.Dispose;
        end;
      finally
        Folder.Delete(lRoot);
      end;
    end;
  end;
  EditorTestRunner = public static class
  public
    class method Main: Integer;
    begin
      var lApplication := NSApplication.sharedApplication;
      var lResults := Runner.RunTests(Discovery.FromType(typeOf(EditorTests))) withListener(new ConsoleTestListener);
      exit if lResults.State = TestState.Succeeded then 0 else 1;
    end;
  end;
end.
