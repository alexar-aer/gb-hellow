unit MacroEngine;

interface

uses
    Graphics,
    Utils,    // Для LZ, TState
    Classes,  // Для TStringList
    NodeUnit, // Для TNode и TScreenNode
    SysUtils; // Для Trim, Pos, SplitString, Val, StrToInt, StrToFloat, StringReplace

type
    // Перечисление возможных команд
    TMacroCommand = (mcAddNode, mcSetState, mcSetWidth,
        mcSetColor, mcSetValue, // Для установки произвольного поля (предположим, Value - это Double)
        mcAddList, mcDeleteNode, mcDeleteList);

    // Запись для хранения одной команды
    TMacroInstruction = record
        Command: TMacroCommand;
        NodeNumber: Integer;
        NodeNumber2: Integer; // Для команд, требующих второй номер (например, связывание)
        NodeList: array of Integer; // Для команд, требующих список узлов
        X, Y: Integer; // Для координат
        ValueName, ValueStr: string; // Для хранения значений в TStringList
        Color: TColor; // Для цвета
        State: TState; // Для состояния
    end;

    TMacroEngine = class
    private
        FInstructions: array of TMacroInstruction;
        FNodeManager: TNode; // Ссылка на TNode для выполнения команд
        function ParseCommand(const Line: string): TMacroInstruction;
        function ParseState(const StateStr: string): TState;
        function ParseColor(const ColorStr: string): TColor;
        procedure ExecuteInstruction(const Instr: TMacroInstruction);
    public
        constructor Create(ANodeManager: TNode);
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
        procedure RecordAddNode(ANumber: Integer; AX, AY: Integer);
        procedure RecordSetState(ANumber: Integer; AState: TState);
        procedure RecordSetWidth(ANumber: Integer; AWidth: Integer);
        procedure RecordSetColor(ANumber: Integer; AColor: TColor);
        procedure RecordSetValue(ANumber: Integer; AValue: Double);
        procedure RecordAddNodeList(ANumber: Integer; const
            AList: array of Integer);
        procedure RecordDeleteNode(ANumber: Integer);
        procedure RecordDeleteNodeList(ANumber: Integer); // Предполагаем, что узел NNN содержит список
    end;

function GetFakeMacro(ANum: Integer = -1; AVal: string = '';
    ACmd: TMacroCommand = mcSetValue): TMacroInstruction;

implementation

function GetFakeMacro(ANum: Integer = -1; AVal: string = '';
    ACmd: TMacroCommand = mcSetValue): TMacroInstruction;
begin
    with Result do begin
        Command := ACmd;// TMacroCommand;
        NodeNumber := ANum;// Integer;
        NodeNumber2 := -1;// Integer; // Для команд, требующих второй номер (например, связывание)
        SetLength(NodeList, 0);//: array of Integer; // Для команд, требующих список узлов
        X := 0;
        Y := 0;// Integer; // Для координат
        ValueName := 'VALUE';
        ValueStr := AVal;// string; // Для хранения значений в TStringList
        Color := clBlack;// TColor; // Для цвета
        State := stEnabled;// TState; // Для состояния
    end;

end; //func
{ TMacroEngine }

constructor TMacroEngine.Create(ANodeManager: TNode);
begin
    inherited Create;
    FNodeManager := ANodeManager;
    ClearMacro; // Инициализируем пустой макрос
end;

destructor TMacroEngine.Destroy;
begin
    ClearMacro;
    inherited;
end;

procedure TMacroEngine.ClearMacro;
begin
    SetLength(FInstructions, 0);
end;

procedure TMacroEngine.AddInstruction(const Instr: TMacroInstruction);
var
    NewLen: Integer;
begin
    NewLen := Length(FInstructions);
    SetLength(FInstructions, NewLen + 1);
    FInstructions[NewLen] := Instr;
end;

// --- Запись команд ---

procedure TMacroEngine.RecordAddNode(ANumber: Integer; AX,
    AY: Integer);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcAddNode;
    Instr.NodeNumber := ANumber;
    Instr.X := AX;
    Instr.Y := AY;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.Color := 0; // Не используется
    Instr.State := stEnabled; // Не используется
    SetLength(Instr.NodeList, 0); // Не используется
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordSetState(ANumber: Integer;
    AState: TState);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcSetState;
    Instr.NodeNumber := ANumber;
    Instr.State := AState;
    Instr.X := 0;
    Instr.Y := 0;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.Color := 0;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordSetWidth(ANumber: Integer;
    AWidth: Integer);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcSetWidth;
    Instr.NodeNumber := ANumber;
    Instr.ValueName := 'WIDTH';
    Instr.ValueStr := LZ(AWidth); // Используем ValueStr для хранения ширины
    Instr.X := 0;
    Instr.Y := 0;
    Instr.Color := 0;
    Instr.State := stEnabled;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordSetColor(ANumber: Integer;
    AColor: TColor);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcSetColor;
    Instr.NodeNumber := ANumber;
    Instr.Color := AColor;
    Instr.X := 0;
    Instr.Y := 0;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.State := stEnabled;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordSetValue(ANumber: Integer;
    AValue: Double);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcSetValue;
    Instr.NodeNumber := ANumber;
    Instr.ValueStr := Format('%e', [AValue]);
    Instr.X := 0;
    Instr.Y := 0;
    Instr.Color := 0;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.State := stEnabled;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordAddNodeList(ANumber: Integer;
    const AList: array of Integer);
var
    Instr: TMacroInstruction;
    I: Integer;
begin
    Instr.Command := mcAddList;
    Instr.NodeNumber := ANumber;
    SetLength(Instr.NodeList, Length(AList));
    for I := 0 to High(AList) do
        Instr.NodeList[I] := AList[I];
    Instr.X := 0;
    Instr.Y := 0;
    Instr.ValueName := 'LIST';
    Instr.ValueStr := '';
    Instr.Color := 0;
    Instr.State := stEnabled;
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordDeleteNode(ANumber: Integer);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcDeleteNode;
    Instr.NodeNumber := ANumber;
    Instr.X := 0;
    Instr.Y := 0;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.Color := 0;
    Instr.State := stEnabled;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

procedure TMacroEngine.RecordDeleteNodeList(ANumber: Integer);
var
    Instr: TMacroInstruction;
begin
    Instr.Command := mcDeleteList;
    Instr.NodeNumber := ANumber;
    Instr.X := 0;
    Instr.Y := 0;
    Instr.ValueName := ''; // Не используется
    Instr.ValueStr := ''; // Не используется
    Instr.Color := 0;
    Instr.State := stEnabled;
    SetLength(Instr.NodeList, 0);
    AddInstruction(Instr);
end;

// --- Выполнение команд ---

procedure TMacroEngine.ExecuteMacro;
begin
    ExecuteInstruction(ParseCommand(AStr));
end;

procedure TMacroEngine.ExecuteInstruction(const Instr:
    TMacroInstruction);
var
    NodeIdx: Integer;
    NewNode: TScreenNode;
    ListIdx: Integer;
    ExistingNode: TScreenNode;
begin
    NodeIdx := Instr.NodeNumber;

    // Проверяем, что индекс в допустимом диапазоне (если команда требует существующего узла)
    // Для команд добавления (mcAddNode, mcAddNodeWithList) NodeIdx может быть использован как Handle или не использоваться вовсе
    // Для простоты предположим, что NodeIdx соответствует индексу в FNodes (Handle = Index)

    case Instr.Command of
        mcAddNode:
            begin
            // Создать ноду с номером NNN по координатам x,y.
            // В TNode.Add(APoint) Handle генерируется автоматически.
            // Для макроса, возможно, нужно, чтобы Handle был равен NodeNumber.
            // Но TNode.Add не принимает Handle. Нужно модифицировать TNode или использовать индекс как Handle.
            // Пока используем возвращаемый индекс как Handle.
            // Проверим, есть ли уже узел с таким Handle (NodeIdx). Если да, обновим его.
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                // Узел существует, обновим его позицию
                    FNodeManager.Position[NodeIdx] := Point(Instr.X,
                        Instr.Y);
                end
                else begin
                // Узел не существует, добавим новый
                // TNode.Add возвращает индекс. Если мы хотим, чтобы Handle был NodeIdx, нужно модифицировать TNode.
                // Для простоты: добавляем, и Handle будет равен возвращаемому индексу.
                    NewNode.Position := Point(Instr.X, Instr.Y);
                    NewNode.Color := GetStandartScreenColors;
                    NewNode.Width := 1;
                    NewNode.State := stEnabled;
                    FNodeManager.Add(NewNode.Position);
                        // Handle = индекс
                // Если Handle не совпадает с NodeIdx, это проблема для воспроизведения.
                // В реальности Handle должен быть уникальным идентификатором, а не просто индексом.
                // Макросы должны использовать Handle, а не индекс.
                // Предположим, что NodeIdx - это Handle (который в текущем TNode равен индексу).
                end;
            end;
        mcSetState:
            begin
            // Установить ноде NNN значение статуса
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                    FNodeManager.States[NodeIdx] := Instr.State;
                end;
            end;
        mcSetWidth:
            begin
            // Установить ноде NNN значение Width
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                    FNodeManager.Width[NodeIdx] :=
                        StrToIntDef(Instr.ValueStr, 0);
                        // Value используется для хранения ширины
                end;
            end;
        mcSetColor:
            begin
            // Установить ноде NNN значение цвета-default
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                    FNodeManager.Color[NodeIdx] := Instr.Color;
                        // Предполагаем, что Color хранится как основной цвет
                // Если нужно установить конкретный цвет в TColors (ColorDefault, ColorSelect и т.д.), нужно уточнить
                end;
            end;
        mcSetValue:
            begin
            // Установить ноде NNN поле "SSS" в значение 123.45 (предположим, это поле Value типа Double)
            // Лучше: добавить поле Value в TScreenNode.
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                    FNodeManager.NodeValues[NodeIdx] :=
                        Instr.ValueStr;
                end;
            end;
        mcAddList:
            begin
            // Создать ноду NNN со списком из нод N1, N2, N...
            // Это сложная команда. В текущем TNode нет структуры для хранения списков связанных узлов.
            // Нужно добавить такое поле в TScreenNode или использовать внешнюю структуру (например, TDictionary<Integer, TList<Integer>>).
            // Для простоты: добавим узел и запомним его Handle (NodeIdx).
            // Связи можно хранить отдельно, например, в TMacroEngine или в TNode (если его модифицировать).
            // Добавим узел
                NewNode.Position := Point(0, 0); // Позиция по умолчанию
                NewNode.Color := GetStandartScreenColors;
                NewNode.Width := 1;
                NewNode.State := stEnabled;
                FNodeManager.Add(NewNode.Position);
                    // Handle = индекс
            // Теперь нужно "связать" его с узлами из списка Instr.NodeList.
            // Это требует дополнительной логики в TNode или в TMacroEngine.
            // Для демонстрации: просто добавим узел.
            end;
        mcDeleteNode:
            begin
            // Удалить ноду NNN
                if (NodeIdx >= 0) and (NodeIdx <
                    FNodeManager.Count) then begin
                    FNodeManager.Delete(NodeIdx); // Предполагаем, что Delete принимает индекс
                // Удаление по индексу может нарушить Handle других узлов.
                // Лучше удалять по Handle, если Handle != Index.
                // В текущем TNode Handle = Index, поэтому это возможно, но небезопасно.
                end;
            end;
        mcDeleteList:
            begin
            // Удалить связанные ноды из списка NNN
            // Опять же, зависит от реализации хранения списков.
            // Предположим, что у узла NodeIdx есть список связанных узлов (который мы не реализовали).
            // Для демонстрации: пропускаем.
            end;
    end;
end;

// --- Загрузка/Сохранение ---

procedure TMacroEngine.LoadFromFile(const FileName: string);
var
    SL: TStringList;
    I: Integer;
    Line: string;
    Instr: TMacroInstruction;
begin
    SL := TStringList.Create;
    try
        SL.LoadFromFile(FileName);
        ClearMacro; // Очищаем старый макрос
        for I := 0 to SL.Count - 1 do begin
            Line := Trim(SL[I]);
            if (Line <> '') and (Line[1] <> '#') then // Пропускаем пустые строки и комментарии
            begin
                try
                    Instr := ParseCommand(Line);
                    AddInstruction(Instr);
                except
                    on E: Exception do
                        raise Exception.Create('Error parsing macro line '
                            + IntToStr(I + 1) + ': ' + Line
                            + '. Details: ' + E.Message);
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
    PartsSL: TStringList; // Используем TStringList для разбиения
    CmdStr: string;
    NameValueStr: string;
    SepPos: Integer;
    I: Integer; // Для цикла по TStringList
begin
    Result.Command := mcAddNode; // Значение по умолчанию
    Result.NodeNumber := -1;
    Result.X := 0;
    Result.Y := 0;
    Result.Color := 0;
    Result.ValueName := '';
    Result.ValueStr := '';
    Result.State := stEnabled;
    SetLength(Result.NodeList, 0);

    // Создаём временный TStringList для разбиения строки
    PartsSL := TStringList.Create;
    try
        // Разделяем строку по пробелам
        // TStringList.Delimiter не работает напрямую для разбиения строки
        // Используем StringReplace, чтобы заменить пробелы на разделитель TStringList
        // и затем LoadFromCSVString (недоступно в D7)
        // Или просто напишем цикл

        // Альтернатива: написать простую функцию разбиения
        // Или использовать старый добрый способ с Pos и Copy

        // --- Старый добрый способ ---
        var CurrentPart: string;
        var CurrentPos: Integer;
        var PrevPos: Integer;
        var LineTrimmed: string;
        LineTrimmed := Trim(Line);
        PrevPos := 1;
        SetLength(PartsSL, 0); // Очищаем

        CurrentPos := Pos(' ', LineTrimmed + ' '); // Добавляем пробел в конец для обработки последнего элемента
        while CurrentPos > 0 do begin
            CurrentPart := Copy(LineTrimmed, PrevPos,
                CurrentPos - PrevPos);
            if CurrentPart <> '' then
                PartsSL.Add(CurrentPart);
            PrevPos := CurrentPos + 1;
            CurrentPos := PosEx(' ', LineTrimmed, PrevPos); // PosEx доступен с D2007, но не в D7
            if CurrentPos = 0 then begin
                // Добавляем оставшуюся часть строки
                CurrentPart := Copy(LineTrimmed, PrevPos, MaxInt);
                if CurrentPart <> '' then
                    PartsSL.Add(CurrentPart);
                Break;
            end;
        end;

        // Если PosEx не доступен, используем Pos в цикле:
        PartsSL.Clear;
        LineTrimmed := Trim(Line) + ' '; // Добавляем пробел в конец для обработки последнего элемента
        PrevPos := 1;
        CurrentPos := Pos(' ', LineTrimmed);
        while CurrentPos > 0 do begin
            CurrentPart := Copy(LineTrimmed, PrevPos,
                CurrentPos - PrevPos);
            if CurrentPart <> '' then
                PartsSL.Add(CurrentPart);
            PrevPos := CurrentPos + 1;
            CurrentPos := Pos(' ', Copy(LineTrimmed, PrevPos,
                MaxInt));
            if CurrentPos > 0 then
                CurrentPos := CurrentPos + PrevPos - 1; // Корректируем позицию
        end;
        // Обработка остатка строки (последнего элемента)
        if PrevPos <= Length(LineTrimmed) then begin
            CurrentPart := Copy(LineTrimmed, PrevPos, MaxInt);
            if CurrentPart <> '' then
                PartsSL.Add(CurrentPart);
        end;

        // Теперь PartsSL.Strings[0] = первая часть, [1] = вторая и т.д.

        if PartsSL.Count = 0 then
            raise Exception.Create('Empty command');

        CmdStr := UpperCase(Trim(PartsSL.Strings[0]));

        case CmdStr of
            'ADD_NODE':
                begin
                    if PartsSL.Count < 4 then
                        raise Exception.Create('ADD_NODE requires 3 arguments: Number X Y');
                    Result.Command := mcAddNode;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    Result.X := StrToInt(Trim(PartsSL.Strings[2]));
                    Result.Y := StrToInt(Trim(PartsSL.Strings[3]));
                end;
            'SET_STATE':
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('SET_STATE requires 2 arguments: Number State');
                    Result.Command := mcSetState;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    Result.State := ParseState(Trim(PartsSL.Strings
                        [2]));
                end;
            'SET_WIDTH':
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('SET_WIDTH requires 2 arguments: Number Width');
                    Result.Command := mcSetWidth;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    Result.Value := StrToFloat(Trim(PartsSL.Strings
                        [2])); // Используем Value для Width
                end;
            'SET_COLOR':
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('SET_COLOR requires 2 arguments: Number Color');
                    Result.Command := mcSetColor;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    Result.Color := StrToInt(Trim(PartsSL.Strings
                        [2])); // Цвет как целое число
                end;
            'SET_VALUE':
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('SET_VALUE requires 2 arguments: Number Name=Value');
                    Result.Command := mcSetValue;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    NameValueStr := Trim(PartsSL.Strings[2]);
                // Euai ciae '=' a no?iea NameValueStr
                    SepPos := Pos('=', NameValueStr);
                    if SepPos = 0 then
                        raise Exception.Create('SET_VALUE format must be Name=Value');
                    Result.ValueName := Copy(NameValueStr, 1,
                        SepPos - 1);
                    Result.ValueStr := Copy(NameValueStr,
                        SepPos + 1, Length(NameValueStr));
                end;
            'ADD_LIST':
                begin
                    if PartsSL.Count < 3 then
                        raise Exception.Create('ADD_NODE_WITH_LIST requires 2 arguments: Number LIST:N1,N2,...');
                    Result.Command := mcAddList;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                    var ListPart := Trim(PartsSL.Strings[2]);
                    if not ListPart.StartsWith('LIST:') then // StartsWith не доступен в D7
                    begin
                    // Заменяем StartsWith
                        if (Length(ListPart) < 5) or (Copy(ListPart,
                            1, 5) <> 'LIST:') then
                            raise Exception.Create('ADD_NODE_WITH_LIST list must start with "LIST:"');
                    end;
                    var NodeListStr := Copy(ListPart, 6,
                        Length(ListPart)); // Oae?aai 'LIST:'
                // Разбиваем NodeListStr по запятым
                    var NodeListSL: TStringList;
                    NodeListSL := TStringList.Create;
                    try
                        NodeListSL.Delimiter := ','; // Устанавливаем разделитель
                        NodeListSL.DelimitedText :=
                            NodeListStr; // Разбиваем строку
                        SetLength(Result.NodeList, NodeListSL.Count);
                        for I := 0 to NodeListSL.Count - 1 do
                            Result.NodeList[I] := StrToInt(Trim
                                (NodeListSL.Strings[I]));
                    finally
                        NodeListSL.Free;
                    end;
                end;
            'DELETE_NODE':
                begin
                    if PartsSL.Count < 2 then
                        raise Exception.Create('DELETE_NODE requires 1 argument: Number');
                    Result.Command := mcDeleteNode;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                end;
            'DELETE_LIST':
                begin
                    if PartsSL.Count < 2 then
                        raise Exception.Create('DELETE_NODE_LIST requires 1 argument: Number');
                    Result.Command := mcDeleteList;
                    Result.NodeNumber := StrToInt(Trim(PartsSL.Strings
                        [1]));
                end;
        else
            raise Exception.Create('Unknown command: ' + CmdStr);
        end;

    finally
        PartsSL.Free; // Обязательно освобождаем TStringList
    end;
end;

function TMacroEngine.ParseState(const StateStr: string): TState;
begin
    if UpperCase(StateStr) = 'STDEFAULT' then
        Result := stEnabled
    else if UpperCase(StateStr) = 'STDISABLE' then
        Result := stDisable
    else if UpperCase(StateStr) = 'STPANNING' then
        Result := stPanning
    else if UpperCase(StateStr) = 'STDRAW' then
        Result := stDrag // Предполагаем, что DRAW соответствует DRAG
    else if UpperCase(StateStr) = 'STSELECT' then
        Result := stSelect
    else if UpperCase(StateStr) = 'STHOVER' then
        Result := stHover
    else if UpperCase(StateStr) = 'STERROR' then
        Result := stError
    else
        raise Exception.Create('Unknown state: ' + StateStr);
end;

function TMacroEngine.ParseColor(const ColorStr: string): TColor;
begin
    // Парсим строку как целое число (TColor в Delphi - это Integer)
    try
        Result := StrToInt(Trim(ColorStr));
    except
        on E: Exception do
            raise Exception.Create('Invalid color format: '
                + ColorStr);
    end;
end;

procedure TMacroEngine.AddMacro(const AStr: string);
begin
    AddInstruction(ParseCommand(AStr));
end;

procedure TMacroEngine.ExecuteAllMacros;
var
    I: Integer;
begin
    for I := 0 to High(FInstructions) do
        ExecuteInstruction(FInstructions[I]);
end;

end.

