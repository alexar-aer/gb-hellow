/// Constants for source collector
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSrcConsts;
{$IFDEF FPC}
{$MODE objfpc}{$H+}
{$WARN 5091 OFF} //Warning of no intialized vars.
{$ENDIF}
interface

const
    CRLF                 = #13#10;
    SPC                  = ' ';
    C_SourceSuffix       = 'Source.txt';
    C_StructSuffix       = 'FolderStructure.txt';
    C_MaxFiles           = 4000;
    C_TreeMid            = '+-- ';
    C_TreeLast           = '\-- ';
    C_TreeVert           = '|   ';
    C_TreeSpace          = '    ';
    C_PadWidth           = 35;
    C_FirstLineMax       = 62;
    /// текстоые (не кодовые) расширения файлов
    C_TextExts               = '.txt.md.csv.json.xml.html.htm.css.js.ini.cfg.dof.dsk.log.'
        +
        'cmd.bat.sh.yml.yaml.sql.dfm.lfm.ion.gitignore.pas.pp.dpr.lpr.inc.dpk.' +
        'lpi.lps.';
    /// кодовые расширения (режим папки)
    C_CodeExts               =
        '.pas.pp.inc.dpr.lpr.dpk.ino.c.py.h.cmd.bat.ps.js.java.html.php.';
    /// каталоги, пропускаемые при обходе в режиме папки
    C_SkipDirs               =
        '|backup|lib|__history|__recovery|.git|.svn|';

implementation

end.

