unit MacroEngine;

interface

uses
    Types,
    Graphics,
    Config,
    Utils,                              // Для LZ, TState
    Classes,                            // Для TStringList
    NodeUnit,                           // Для TNode и TScreenNode
    SysUtils; // Для Trim, Pos, SplitString, Val, StrToInt, StrToFloat, StringReplace

type
    // Перечисление возможных команд
    TMacroCommand = (mcAddNode, mcSetState, mcSetWidth,
        mcSetColor, mcSetValue,  // Для установки произвольного поля (предположим, Value - это Double)
        mcAddList, mcDeleteNode, mcDeleteList);

    // Запись для хранения одной команды
    TMacroInstruction = record
        Command: TMacroCommand;
        NodeNumber: Integer;
        NodeNumber2: Integer; // Для команд, требующих второй номер (например, связывание)
        NodeList: TIntegerDynArray;     // Для команд, требующих список узлов
        X, Y: Integer;                  // Для координат
        ValueName, ValueStr: string;    // Для хранения значений в TStringList
        Color: TColor;                  // Для цвета
        State: TState;                  // Для состояния
    end;

    TMacroEngine = class
    private
        FInstructions: array of TMacroInstruction;
        FNodeManager: TNode;            // Ссылка на TNode для выполнения команд
        FMacroEnable: Boolean;
        function ParseCommand(const Line: string): TMacroInstruction;
        function ParseState(const StateStr: string): TState;
        procedure ExecuteInstruction(const Instr: TMacroInstruction);
    public
        constructor Create(AConfig: TConfig);
        destructor Destroy; override;

        // Методы для работы с макросами
        procedure LoadFromFile(const FileName: string);
        procedure SaveToFile(const FileName: string);
        procedure ExecuteAllMacros;
        procedure ExecuteMacro(const AStr: string);
        procedure ClearMacro;

        // Методы для добавления инструкций вручную (для записи)
        procedure AddMacro(const AStr: string);
        procedure AddInstruction(const Instr: TMacroInstruction);
        procedure AddList(ANumber: Integer; const AList:
            array of Integer);
        procedure DeleteNode(ANumber: Integer);
        procedure DeleteList(ANumber: Integer);  // Предполагаем, что узел NNN содержит список
        property MacroEnable: Boolean read FMacroEnable
            write FMacroEnable;
    end;

function GetFakeMacro(ANum: Integer = -1; AVal: string = '';
    ACmd: TMacroCommand = mcSetValue): TMacroInstruction;

function StrCmdToCommand(AStrCmd: string = 'NODE'): TMacroCommand;

implementation

uses
    StrUtils;

function GetFakeMacro(ANum: Integer = -1; AVal: string = '';
    ACmd: TMacroCommand = mcSetValue): TMacroInstruction;
begin
    with Result do begin
        Command := ACmd;                // TMacroCommand;
        NodeNumber := ANum;             // Integer;
        NodeNumber2 := -1; // Для команд, требующих второй номер (например, связывание)
        SetLength(NodeList, 0);         // Для команд, требующих список узлов
        X := 0;
        Y := 0;                         // Integer; // Для координат
        ValueName := 'VALUE';           // string;  // Для Параметра
        ValueStr := AVal;               // string;  // Для значения Параметра
        Color := CColorDefault;               // Для цвета
        State := stDefault;             // Для состояния
    end;                                // with Result
end;                                    //func

function StrCmdToCommand(AStrCmd: string = 'NODE'): TMacroCommand;
begin
    Result := mcAddNode;
    if AStrCmd = 'STATE' then
        Result := mcSetState
    else if AStrCmd = 'WIDTH' then
        Result := mcSetWidth
    else if AStrCmd = 'COLOR' then
        Result := mcSetColor
    else if AStrCmd = 'VALUE' then
        Result := mcSetValue
    else if AStrCmd = 'LIST' then
        Result := mcAddList
    else if AStrCmd = 'DELETE' then
        Result := mcDeleteNode
    else if AStrCmd = 'DELIST' then
        Result := mcDeleteList;
end;                                    //func StrCmdToCommand
{ TMacroEngine }

constructor TMacroEngine.Create(AConfig: TConfig);
begin
    inherited Create;
    if AConfig <> nil then begin
        FNodeManager := AConfig.Nodes;
        ClearMacro;                         // Инициализируем пустой макрос
    end;
end;

destructor TMacroEngine.Destroy;
begin
    ClearMacro;
    inherited;
end;

procedure TMacroEngine.ClearMacro;
var
    i: Integer;
begin
    i := Length(FInstructions) - 1;
    while i > 0 do begin
        SetLength(FInstructions[i].NodeList, 0);
        Dec(i);
    end;
    ;//while i>=0
    SetLength(FInstructions, 0);
end;

procedure TMacroEngine.AddInstruction(const Instr: TMacroInstruction);
var
    NewLen: Integer;
begin
    if MacroEnable then begin
        NewLen := Length(FInstructions);
        SetLength(FInstructions, NewLen + 1);
        FInstructions[NewLen] := Instr;
    end;//if MacroEnabled
end;

// --- Запись списка команд ---

procedure TMacroEngine.AddList(ANumber: Integer; const AList:
    array of Integer);
var
    Instr: TMacroInstruction;
    i: Integer;
begin
    Instr := GetFakeMacro(ANumber, 'LIST', mcAddList);
    SetLength(Instr.NodeList, Length(AList));
    for i := 0 to High(AList) do
        Instr.NodeList[i] := AList[i];
    AddInstruction(Instr);
end;

// --- Выполнение команд ---

procedure TMacroEngine.ExecuteMacro;
begin
    if MacroEnable then
        ExecuteInstruction(ParseCommand(AStr));
end;

procedure TMacroEngine.ExecuteInstruction(const Instr:
    TMacroInstruction);
begin
    if MacroEnable then
        with Instr do
            case Command of
                mcAddNode:
                    FNodeManager.Add(Point(X, Y));
                mcSetState:
                    FNodeManager.States[NodeNumber] := State;
                mcSetWidth:
                    FNodeManager.Width[NodeNumber] :=
                        StrToIntDef(ValueStr, 1);
                mcSetColor:
                    FNodeManager.Color[NodeNumber] := Color;
                mcSetValue:
                    FNodeManager.NodeValues[NodeNumber] := ValueStr;
                mcAddList:
                    FNodeManager.SetValue(NodeNumber, 'LIST',
                        IntArrayToString(NodeList));
                mcDeleteNode:
                    FNodeManager.Delete(NodeNumber);
                mcDeleteList:
                    FNodeManager.SetValue(NodeNumber, 'LIST',
                        ''); //clear Value 'LIST'
            end; //case Command
end;

// --- Загрузка/Сохранение ---

procedure TMacroEngine.LoadFromFile(const FileName: string);
var
    SL: TStringList;
    i: Integer;
    Line: string;
begin
    SL := TStringList.Create;
    try
        SL.LoadFromFile(FileName);
        ClearMacro;                     // Очищаем старый макрос
        for i := 0 to SL.Count - 1 do begin
            Line := Trim(SL[i]);
            if (Line <> '') and (Line[1] <> '#') then
                {// Пропускаем пустые строки и комментарии}
            begin
                try
                    AddInstruction(ParseCommand(Line));
                except
                    on E: Exception do
                        raise Exception.Create('Error parsing macro line '
                            + LZ(i + 1) + ': ' + Line +
                            '. Details: ' + E.Message);
                end;
            end;
        end;
    finally
        SL.Free;
    end;
end;

procedure TMacroEngine.SaveToFile(const FileName: string);
var
    SL: TStringList;
    I, J: Integer;
    Line: string;
begin
    SL := TStringList.Create;
    try
        SL.Add('# Macro file generated by MacroEngine');
        for I := 0 to High(FInstructions) do begin
            case FInstructions[I].Command of
                mcAddNode:
                    Line := LZ(FInstructions[I].NodeNumber)
                        + '_POS=' + Pos2Str(FInstructions[I].X,
                        FInstructions[I].Y);
                mcSetState:
                    Line := LZ(FInstructions[I].NodeNumber)
                        + '_STATE=' + GetStates(FInstructions
                        [I].State);
                mcSetWidth:
                    Line := LZ(FInstructions[I].NodeNumber)
                        + '_WIDTH=' + FInstructions[I].ValueStr;
                mcSetColor:
                    Line := LZ(FInstructions[I].NodeNumber)
                        + '_COLOR=' + ColorToString(FInstructions
                        [I].Color);
                mcSetValue:
                    Line := LZ(FInstructions[I].NodeNumber)
                        + '_' + FInstructions[I].ValueName +
                        '=' + FInstructions[I].ValueStr;
                mcAddList:
                    begin
                        Line := LZ(FInstructions[I].NodeNumber)
                            + '_LIST=';
                        for J := 0 to High(FInstructions[I].NodeList)
                            do begin
                            if J > 0 then
                                Line := Line + ',';
                            Line := Line + LZ(FInstructions[I].NodeList
                                [J]);
                        end;
                    end;
                mcDeleteNode:
                    Line := 'DELETE_NODE ' + LZ(FInstructions
                        [I].NodeNumber);
                mcDeleteList:
                    Line := 'DELETE_LIST ' + LZ(FInstructions
                        [I].NodeNumber);
            else
                Line := '# UNKNOWN_COMMAND'; // Для безопасности
            end;
            SL.Add(Line);
        end;
        SL.SaveToFile(FileName);
    finally
        SL.Free;
    end;
end;

// --- Парсинг ---

function TMacroEngine.ParseCommand(const Line: string):
    TMacroInstruction;
var
    Command: TMacroCommand;
    PartsSL: TStringList; // Используем TStringList для разбиения
    NodeListSL: TStringList;
    CmdStr: string;
    NameValueStr: string;
    SepPos: Integer;
    i: Integer;     // Для цикла по TStringList
    CurrentPart: string;
    CurrentPos: Integer;
    PrevPos: Integer;
    LineTrimmed: string;
    ListPart, NodeListStr: string;
begin
    Result := GetFakeMacro(-1, 'VALUE', mcAddNode);

    // Создаём временный TStringList для разбиения строки
    PartsSL := TStringList.Create;
    try
        // Разделяем строку по пробелам
        // Используем StringReplace, чтобы заменить пробелы на разделитель TStringList
        LineTrimmed := Trim(Line);
        PrevPos := 1;

        CurrentPos := Pos(' ', LineTrimmed + ' ');  // Добавляем пробел в конец для обработки последнего элемента
        while CurrentPos > 0 do begin
            CurrentPart := Copy(LineTrimmed, PrevPos,
                CurrentPos - PrevPos);
            if CurrentPart <> '' then
                PartsSL.Add(CurrentPart);
            PrevPos := CurrentPos + 1;
            CurrentPos := PosEx(' ', LineTrimmed, PrevPos);
            if CurrentPos = 0 then begin
                // Добавляем оставшуюся часть строки
                CurrentPart := Copy(LineTrimmed, PrevPos, MaxInt);
                if CurrentPart <> '' then
                    PartsSL.Add(CurrentPart);
                Break;
            end;
        end;

        // Теперь PartsSL.Strings[0] = первая часть, [1] = вторая и т.д.

        if PartsSL.Count = 0 then
            raise Exception.Create('Empty command');

        Command := StrCmdToCommand(UpperCase(Trim(PartsSL.Strings
            [0])));

        case Command of
            mcAddNode:
                begin
                    if PartsSL.Count < 4 then
                        raise Exception.Create('NODE requires 3 arguments: Number X Y');
                    Result.Command := mcAddNode;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    Result.X := StrToIntDef(Trim(PartsSL.Strings
                        [2]), -1);
                    Result.Y := StrToIntDef(Trim(PartsSL.Strings
                        [3]), -1);
                end;
            mcSetState:
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('STATE requires 2 arguments: Number State');
                    Result.Command := mcSetState;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    Result.State := ParseState(Trim(PartsSL.Strings
                        [2]));
                end;
            mcSetWidth:
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('WIDTH requires 2 arguments: Number Width');
                    Result.Command := mcSetWidth;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    Result.ValueStr := TrimLZ(PartsSL.Strings[2]);
                end;
            mcSetColor:
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('COLOR requires 2 arguments: Number Color');
                    Result.Command := mcSetColor;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    Result.Color := StringToColor(Trim(PartsSL.Strings
                        [2]));  // Цвет как целое число
                end;
            mcSetValue:
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('VALUE requires 2 arguments: Number Name=Value');
                    Result.Command := mcSetValue;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    NameValueStr := Trim(PartsSL.Strings[2]);
                        // Параметр=Значение
                    SepPos := Pos('=', NameValueStr);
                    if SepPos = 0 then
                        raise Exception.Create('VALUE String format must be: Name=Value');
                    Result.ValueName := Copy(NameValueStr, 1,
                        SepPos - 1);
                    Result.ValueStr := Copy(NameValueStr,
                        SepPos + 1, MaxInt);
                end;
            mcAddList:
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('LIST requires 2 arguments: Number LIST:001,002,...');
                    Result.Command := mcAddList;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                    ListPart := Trim(PartsSL.Strings[2]);
                    if (Length(ListPart) > 5) and (Pos(ListPart,
                        'LIST:') = 1) then
                        NodeListStr := Copy(ListPart, 6,
                            MaxInt) // Пропуск 'LIST:'
                    else
                        raise Exception.Create('LIST value must start with "LIST:"');

          // Разбиваем NodeListStr по запятым
                    NodeListSL := TStringList.Create;
                    try
                        NodeListSL.Delimiter := ','; // Устанавливаем разделитель
                        NodeListSL.DelimitedText :=
                            NodeListStr;  // Разбиваем строку
                        SetLength(Result.NodeList, NodeListSL.Count);
                        for i := 0 to NodeListSL.Count - 1 do
                            Result.NodeList[i] :=
                                StrToIntDef(Trim(NodeListSL.Strings
                                [i]), -1);
                    finally
                        NodeListSL.Free;
                    end;
                end;
            mcDeleteNode:
                begin
                    if PartsSL.Count < 2 then
                        raise Exception.Create('DELETE requires 1 argument: Number');
                    Result.Command := mcDeleteNode;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                end;
            mcDeleteList:
                begin
                    if PartsSL.Count < 2 then
                        raise Exception.Create('DELIST requires 1 argument: Number');
                    Result.Command := mcDeleteList;
                    Result.NodeNumber := StrToIntDef(TrimLZ(PartsSL.Strings
                        [1]), -1);
                end;
        else
            raise Exception.Create('Unknown command: ' + CmdStr);
        end;

    finally
        PartsSL.Free;                   // Обязательно освобождаем TStringList
    end;
end;

function TMacroEngine.ParseState(const StateStr: string): TState;
begin
    if UpperCase(StateStr) = 'DEFAULT' then
        Result := stDefault
    else if UpperCase(StateStr) = 'DISABLE' then
        Result := stDisable
    else if UpperCase(StateStr) = 'PANNING' then
        Result := stPanning
    else if UpperCase(StateStr) = 'DRAG' then
        Result := stDrag
    else if UpperCase(StateStr) = 'SELECT' then
        Result := stSelect
    else if UpperCase(StateStr) = 'HOVER' then
        Result := stHover
    else if UpperCase(StateStr) = 'ERROR' then
        Result := stError
    else
        raise Exception.Create('Unknown state: ' + StateStr);
end;

procedure TMacroEngine.AddMacro(const AStr: string);
begin
    if MacroEnable then
        AddInstruction(ParseCommand(AStr));
end;

procedure TMacroEngine.ExecuteAllMacros;
var
    I: Integer;
begin
    for I := 0 to High(FInstructions) do
        ExecuteInstruction(FInstructions[I]);
end;

procedure TMacroEngine.DeleteList(ANumber: Integer);
begin
    FNodeManager.Delete(ANumber);
end;

procedure TMacroEngine.DeleteNode(ANumber: Integer);
begin
    FNodeManager.Delete(ANumber);
end;

end.

