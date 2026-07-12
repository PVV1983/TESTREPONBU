--	25	-	HLPDSK-103447 - fixed 1C with A0
--	24	-	HLPDSK-103447 - fixed 1C with A0
--	23	-	HLPDSK-103447 - fixed 1C with A0
--	22	- 	DEVSC-42156 - changing NBU from 01/11/2023
--	21	-	DEVSC-38910 - changing NBU from 01/04/2023
IF	OBJECT_ID('dbo.sc_SetVersion')	IS NOT NULL
	EXEC	dbo.sc_SetVersion
		@TaskCode	= 'rp_RepoXML_Proc_1C'
        ,	@Build		= 25
        ,	@Version	= '1.025 from 08.04.2024'
        ,	@TaskName	= 'Репозитарный файл 1C'
GO

IF	OBJECT_ID( 'dbo.rp_RepoXML_Proc_1C' )	IS NOT NULL
	DROP	PROCEDURE	dbo.rp_RepoXML_Proc_1C
GO

--   SELECT DATEDIFF(day,'','2018-08-01')
--   EXEC dbo.rp_RepoXML_Proc_1C @XMLFileId = 840, @DebugLevel =    4

CREATE	PROCEDURE	dbo.rp_RepoXML_Proc_1C
	@XMLFileId		TRowId		=	NULL 
,	@DebugLevel		TFlag		=	0	 -- Флаг вывода дебажной информации
AS
BEGIN

SET	NOCOUNT		ON
SET	QUERY_GOVERNOR_COST_LIMIT	10000000000
SET	LOCK_TIMEOUT	300000

---------------------------------------------------------------------------------------------------------
--	ОБЪЯВЛЕНИЕ ПЕРЕМЕННЫХ
DECLARE	
	@D1			TDate
,	@D2			TDate
,	@ReportDate		TDate
,	@Issue			TInt	
,	@t			TDatetime	-- Отладка
,	@Delta			TRowId		-- Отладка		
--	алгоритмы
,	@IsBank			TFlag		-- режим локальности для банков (1 - УГБ, 2 - ПУМБ, 3 - Мега, 4 - Коминвест, 5 - ПРОКРЕДИТ, 6 - Универсал, 7 - Конкорд, 10-Мета)
,	@IsF006LikeA0		TFlag		= 0-- (0-F006 without changing, 1-F006 like A0)
,	@EKP_04			TCode		=	'AA0004'
--   Репозитарий 3
,	@SchemaId		TRowId              -- Схема
,	@A010			TTag
,	@A010_A0		TTag		=	'A0'
,	@TableId		TRowId
,	@TLinkId		TRowId
,	@FileIdA0		TRowId
---------------------------------------------------------------------------------------------------------
--	ТАБЛИЦЫ
--РЕПОЗИТАРИЙ 3
CREATE	TABLE	#ProtLinks1C
(	FileNo			int	NOT NULL
,	TableNo			int	NOT NULL
,	PRIMARY	KEY	(TableNo, FileNo)
)

CREATE	TABLE	#DataXML1C   -- данные для файла XML
(	Id		int		IDENTITY
,	[No]		int		NULL
,	EKP		varchar(6)	NULL           
,	D060_1		varchar(2)	NULL		
,	F006		varchar(1)	NULL		
,	D060_2		varchar(2)	NULL		
,	Q007_1		varchar(10)	NULL		
,	Q007_2		varchar(10)	NULL		
,	K025		varchar(8)	NULL		
,	Q001		varchar(80)	NULL		
,	
)

CREATE	TABLE	#RepoStoreXML_A0_Data
(	[No]		TRowId		PRIMARY	KEY
,	Ku		VarChar(2)	NULL
,	EKP		varchar(6)	NULL           
,	D060		VarChar(2)	NULL		
,	D060_2		VarChar(2)	NULL		
,	K014		VarChar(1)	NULL		
,	F071		VarChar(1)	NULL		
,	F006		VarChar(1)	NULL		
,	Z275		VarChar(1)	NULL		
,	Z272		VarChar(1)	NULL		
,	F023		VarChar(1)	NULL		
,	T080		TBigInt		NULL	
,	
)

CREATE	TABLE	#PreData_A0
(	RowNo			TFlag		NOT NULL
,	Code			TCode		NOT NULL
,	[Value]			varchar(2000)	NULL
,	PRIMARY	KEY	(RowNo, Code)
)

CREATE	TABLE	#Protocol1C
-- данные для файла XML
(	Line		INT		IDENTITY	PRIMARY KEY
,	LineId		BIGINT		NULL
,	TableNo		int		NULL
,	EKP		varchar(6)	NULL           
,	D060_1		varchar(2)	NULL		
,	Z272		varchar(1)	NULL		
,	F006		varchar(1)	NULL		
,	D060_2		varchar(2)	NULL		
,	Q007_1		varchar(10)	NULL		
,	Q007_2		varchar(10)	NULL		
,	K025		varchar(8)	NULL		
,	Q001		varchar(80)	NULL		
,	M001		varchar(10)	NULL	,	
)

CREATE	TABLE	#RepoXMLRows1C
(	RowNo		TFlag		NOT NULL
,	ColumnId	TRowId		NOT NULL
,	[Value]		TInfo		NULL
,	PRIMARY	KEY	(RowNo, ColumnId)
)

CREATE	TABLE	#TempRepoXMLRows1C
(	Id		Int		NOT NULL
,	[No]		Int		PRIMARY	KEY	,
)


---------------------------------------------------------------------------------------------------------
--	Настройки
SELECT	TOP 1
	@A010		= A010
,	@D1		= DateFrom
,	@D2		= DateInto
,	@ReportDate	= ReportDate
,	@SchemaId	= SchemaId
FROM	dbo.RepoXMLFiles
WHERE	Id		= @XMLFileId

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

--------------------------------------------------------------------------------------------------------
SELECT    @IsBank	=	CASE	RTRIM(LTRIM(BankCode))		
					WHEN	'320478'	THEN 1
					WHEN	'334851'	THEN 2
					WHEN	'351629'	THEN 3
					WHEN	'380117'	THEN 3
					WHEN	'312248'	THEN 4
					WHEN	'320984'	THEN 5
					WHEN	'322001'	THEN 6
					WHEN	'307350'	THEN 7
					WHEN	'313582'	THEN 10
					ELSE	0
				END
FROM	dbo.Branchs
WHERE	Id	= dbo.fn_GetBranchId()

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

SET	@IsF006LikeA0			=	dbo.fn_GetRepoFlag(@A010	,'IsF006LikeA0'		,@IsF006LikeA0)	

IF	@DebugLevel & 0x4 != 0
BEGIN
	print	'Настройки'
	select	@A010		A010
		
	SELECT	@t	= GETDATE()		,
		@Delta	= DATEDIFF( ms, @t, GETDATE() ) 
	RAISERROR( ' * (%4d) 1C-Начало...', 0, 1, @Delta )	WITH NOWAIT
END

--	Даты
SELECT	@D1		= ISNULL( @D1, DATEDIFF(Day, '', getdate()))
,	@D2		= ISNULL( @D2, DATEDIFF(Day, '', getdate()))

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN
----------------------------------------------------------------------------------------
--	РАСЧЕТ
IF	@DebugLevel & 0x4 != 0
BEGIN

	SELECT	@t	= GETDATE()		,
		@Delta	= DATEDIFF( ms, @t, GETDATE() ) 
	RAISERROR( ' * (%4d) 1C-Data1C...', 0, 1, @Delta )	WITH NOWAIT

END
----------------------------------------------------------------------------------------
--РЕПОЗИТАРИЙ 3
--НАЧАЛО
INSERT	INTO	#DataXML1C
(	EKP
,	D060_1
,	F006
,	D060_2
,	Q007_1
,	Q007_2
,	K025
,	Q001
)
SELECT 	DISTINCT
	'A1C004'					EKP
,	LEFT(kb.Z230, 2)				D060_1
,	ISNULL(LEFT(kb.TYPE_CARDS, 1),'#')		F006
,	ISNULL(NULLIF(LEFT(kb.Z230_ADD, 2),''),ISNULL(NULLIF(LEFT(kb.Z230_ADD, 2),''),''))
							D060_2
,	CASE	WHEN ISNULL(kb.DATA_O,'') = ''
		THEN NULL
		ELSE kb.DATA_O
	END						Q007_1
,	CASE	WHEN ISNULL(kb.DATA_C,'') = ''
		THEN NULL
		ELSE kb.DATA_C
	END						Q007_2
,	CASE	WHEN ISNULL(LEFT(CONVERT(VARCHAR(8),kb.CODE_BINS), 8),'') = ''
		THEN NULL
		ELSE LEFT(CONVERT(VARCHAR(8),kb.CODE_BINS), 8)
	END						K025
,	CASE	WHEN ISNULL(LEFT(kb.TXT, 80),'') = ''
		THEN NULL
		ELSE LEFT(kb.TXT, 80)
	END						Q001
FROM	dbo.KOD_BINS	kb
     
IF	@@ERROR <> 0
	GOTO	ERR_TRAN

UPDATE	#DataXML1C
SET	D060_1	=	CASE	D060_1	WHEN	'51'	THEN	'66'
					WHEN	'52'	THEN	'65'
					WHEN	'11'	THEN	'67'
					WHEN	'00'	THEN	'00'
					WHEN	''	THEN	'#'
					ELSE	D060_1
			END
,	D060_2	=	CASE	D060_2	WHEN	'51'	THEN	'66'
					WHEN	'52'	THEN	'65'
					WHEN	'11'	THEN	'67'
					WHEN	'00'	THEN	'00'
					WHEN	''	THEN	'#'
					ELSE	D060_2
			END

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

INSERT INTO	#Protocol1C
(	EKP
,	D060_1
,	F006	
,	D060_2	
,	Q007_1	
,	Q007_2	
,	K025	
,	Q001	
)
SELECT	EKP
,	D060_1
,	F006
,	D060_2
,	Q007_1
,	Q007_2
,	K025
,	Q001
FROM	#DataXML1C

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	@A010_A0
AND	ReportDate		=	@ReportDate
AND	InputKind		=	2
AND	CheckState & 0x1	=	0 
ORDER BY 
	[No]	DESC

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	@A010_A0
AND	ReportDate		=	@ReportDate
AND	InputKind		=	1
AND	CheckState & 0x1	=	0 
AND	@FileIdA0		IS	NULL
ORDER BY 
	[No]	DESC

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	@A010_A0
AND	ReportDate		=	@ReportDate
AND	InputKind		=	0
AND	CheckState & 0x1	=	0 
AND	@FileIdA0		IS	NULL
ORDER BY 
	[No]	DESC

IF	@FileIdA0	IS	NULL
BEGIN
	PRINT	'Відсутні дані файла А0X для порівняння, перевірка буде здійснена при поданні файла А0X'
		         
	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN
END	ELSE
IF	@IsF006LikeA0	=	1
BEGIN
	INSERT	INTO	#PreData_A0
	(	RowNo
	,	Code
	,	[Value]
	)
	SELECT	r.RowNo
	,	r.Code
	,	r.[Value]
	FROM	dbo.sv_RepoXMLData	AS r	(FORCESEEK)
	WHERE	r.[Status]	= 1
	AND	r.XMLFileId	= @FileIdA0

	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN
	
	INSERT	INTO	#RepoStoreXML_A0_Data
	(	[No]
	,	Ku
	,	EKP		
	,	D060
	,	D060_2
	,	K014	
	,	F071	
	,	F006	
	,	Z275	
	,	Z272	
	,	F023	
	,	T080
	)
	SELECT	y.RowNo
	,	y.Ku
	,	y.EKP		
	,	y.D060
	,	y.D060_2
	,	y.K014	
	,	y.F071	
	,	y.F006	
	,	y.Z275	
	,	y.Z272	
	,	y.F023	
	,	y.T080
	FROM	#PreData_A0	AS	x
	PIVOT	(	MAX(x.Value)  
			FOR x.Code IN ([KU],[EKP],[D060],[D060_2],[K014],[F071],[F006],[Z275],[Z272],[F023],[T080])  
		)		AS	y
	     
	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN

	DELETE	#DataXML1C
	WHERE	NOT EXISTS	(
				SELECT 1
				FROM	#RepoStoreXML_A0_Data	x1
				WHERE	x1.EKP		=	@EKP_04
				AND	x1.D060		=	#DataXML1C.D060_1
				AND 	x1.F006		=	#DataXML1C.F006
				AND	x1.D060_2	=	#DataXML1C.D060_2
				)

	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN

END

IF	@DebugLevel & 0x4 != 0
BEGIN
	SELECT	'#DataXML1C', * FROM #DataXML1C

	SELECT	'#Protocol1C', * FROM #Protocol1C
	
	SELECT	@t	= GETDATE()		,
		@Delta	= DATEDIFF( ms, @t, GETDATE() ) 
	RAISERROR( ' * (%4d) 1C-#DataXML1C...', 0, 1, @Delta )	WITH NOWAIT

	GOTO EXITSTAT
END

UPDATE	a
SET	[No]		=	a2.[No]
FROM	#DataXML1C	AS	a
JOIN	(	SELECT	Id
		,	ROW_NUMBER () OVER ( ORDER BY EKP, D060_1)	AS [No]
		FROM	#DataXML1C
	)	AS a2
	ON	a2.Id		= a.Id

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

INSERT	INTO	#RepoXMLRows1C
(	RowNo
,	ColumnId
,	[Value]
)
SELECT	x.[No]
,	c.Id
,	CASE	c.Code
		WHEN	'EKP'		THEN	x.EKP
		WHEN	'D060_1'	THEN	x.D060_1
		WHEN	'F006'		THEN	x.F006
		WHEN	'D060_2'	THEN	x.D060_2
		WHEN	'Q007_1'	THEN	x.Q007_1
		WHEN	'Q007_2'	THEN	x.Q007_2
		WHEN	'K025'		THEN	x.K025
		WHEN	'Q001'		THEN	x.Q001
	END
FROM	dbo.RepoXMLSchemaColumns	AS	c
CROSS
JOIN	#DataXML1C			AS	x
WHERE	c.SchemaId	=	@SchemaId

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

INSERT	INTO	dbo.RepoXMLRows
(	XMLFileId
,	[No]
)
OUTPUT
	INSERTED.[No]
,	INSERTED.Id 
INTO	#TempRepoXMLRows1C
(	[No]
,	Id
)
SELECT	DISTINCT
	@XMLFileId
,	RowNo
FROM	#RepoXMLRows1C

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

INSERT	INTO	dbo.RepoXMLData
(	RowId
,	ColumnId
,	[Value]
)
SELECT	
	t.Id
,	r.ColumnId
,	r.[Value]
FROM	#RepoXMLRows1C		AS r
JOIN	#TempRepoXMLRows1C	AS t
ON	t.[No]			= r.RowNo

IF	@@ERROR <> 0
	GOTO	ERR_TRAN

---------------------------------------------------------------------------------------------------
--	Связь с протоколом
INSERT	INTO	#ProtLinks1C
(	FileNo
,	TableNo
)
SELECT	DISTINCT
	R.[No]
,	p.Line
FROM	#Protocol1C	     AS		p
JOIN	#DataXML1C	     AS		R
	ON	ISNULL(R.EKP,'')	= ISNULL(P.EKP,'')
	AND	ISNULL(R.D060_2,'')	= ISNULL(P.D060_2,'')
	AND	ISNULL(R.K025,'')	= ISNULL(P.K025,'')

IF	@@ERROR <> 0
	GOTO	ERR_TRAN
---------------------------------------------------------------------------------------------------
IF	@XMLFileId	IS NOT NULL
BEGIN
	--	Протокол
	--	Инициализация колонок схемы таблицы
	EXEC	sc_RepoXML_InitTableColumn	'EKP'		,'EKP'				,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'D060_1'	,'Плат. система_1'		,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'F006'		,'Код вида носит. инф-ии'	,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'D060_2'	,'Плат. система_2'		,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'Q007_1'	,'Дата нач. эмисс.'		,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'Q007_2'	,'Дата оконч. эмисс.'		,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'K025'		,'Ид эмитента ЭПС'		,'Tsrting'		,NULL
	EXEC	sc_RepoXML_InitTableColumn	'Q001'		,'Название вида ЭПС'		,'Tsrting'		,NULL
		--	Инициализация схемы таблицы
	EXEC	sc_RepoXML_InitTable	'Протокол 1C', 'RepoXMLStoreProt_1C', 'sv_RepoXMLStoreProt_1C',	@TableId	OUT
	--	Инициализация таблицы
	EXEC	sc_RepoXML_InitTableLink @XMLFileId, @TableId, 'RepoXMLStoreLinks_1C', 'sv_RepoXMLStoreLinks_1C',	@TLinkId	OUT
	--	Отчистка таблицы
	--EXEC	sc_RepoXML_Clear_Table	@TableId
/*
	UPDATE	p
	SET	TableNo			= pl.TableNo
	FROM	#Protocol1C		AS	p
	JOIN	#ProtLinks1C		AS	pl
		ON	pl.Id		=	p.LineId


	IF	@@ERROR <> 0
		GOTO	ERR_TRAN
*/
	--	Вставка данных
	INSERT	INTO	dbo.RepoXMLStoreProt_1C		WITH (TABLOCK)
	(	TableId
	,	[No]
	,	EKP	
	,	D060_1	
	,	F006	
	,	D060_2	
	,	Q007_1	
	,	Q007_2	
	,	K025	
	,	Q001	
	)
	SELECT	@TableId
	,	Line
	,	EKP	
	,	D060_1	
	,	F006	
	,	D060_2	
	,	Q007_1	
	,	Q007_2	
	,	K025	
	,	Q001	
	FROM	#Protocol1C	          AS p
	
	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN

	--	вставка связей между протоколом и файлом
	INSERT	INTO	dbo.RepoXMLStoreLinks_1C	WITH (TABLOCK)
	(	TLinkId
	,	XRowNo
	,	TRowNo	
	)
	SELECT	@TLinkId
	,	FileNo
	,	TableNo
	FROM	#ProtLinks1C

	IF	@@ERROR <> 0
		GOTO	ERR_TRAN

END
----------------------------------------------------------------------------------------
--РЕПОЗИТАРИЙ 3
--ОКОНЧАНИЕ
----------------------------------------------------------------------------------------
END
EXITSTAT:
	RETURN	1

ERR_TRAN:
	RAISERROR( '* Ошибка построения отчета!', 16, -1 )
	RETURN	0
GO

GRANT	EXECUTE
ON	dbo.rp_RepoXML_Proc_1C
TO	SC_SysOps
,	SC_Keepers
,	SC_Operators
,	SC_Servers
GO
