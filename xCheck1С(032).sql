--	32	-	HLPDSK-99963 fixed set fileid A0
--	31	-	HLPDSK-99844 fixed insert A0
--	30	-	HLPDSK-99289 fixed NBU from 01/11/2023
--	29	-	DEVSC-42156 changing NBU from 01/11/2023
--	28	-	DEVSC-38910 chaching NBU from 01/04/2023
--	27	-	DEVSC-35719 отладка изменение НБУ от 01.08.2022
--	26	-	DEVSC-35719 изменение НБУ от 01.08.2022
--	25	-	HLPDSK-86139 отладка критичности по контролям
EXEC dbo.sc_SetVersion	
	@TaskCode	=	'dbo.sc_RepoXML_Check_1C'
,	@Version	=	'1.032 from 30.11.2023'
,	@Build		=	32
,	@TaskName	=	'Проверка файла 1C'
GO

IF	OBJECT_ID('dbo.sc_RepoXML_Check_1C') IS NOT NULL
	DROP	PROCEDURE	dbo.sc_RepoXML_Check_1C
GO
--	EXEC sc_RepoXML_Check_1C 704
CREATE	PROCEDURE	dbo.sc_RepoXML_Check_1C
	@XMLFileId		TRowId
AS
BEGIN
SET	NOCOUNT	ON

DECLARE	@A010			TTag
,	@D2			TDate
,	@D1			TDate
,	@ReportDate		TDate
,	@ReportDateTxt		varchar(8)
,	@ProcName		TInfo
,	@Issue			TRowId
,	@ConsXMLFileId		TRowId
,	@DateInto		TDate
,	@SelfBranchId		TRowId
,	@BankCode		TCode
,	@SelfState		TCode
,	@SelfClientId		TRowId
,	@FileIdA0		TRowId

CREATE	TABLE	#PreData_1C
(	RowNo			TFlag		NOT NULL
,	Code			TCode		NOT NULL
,	[Value]			varchar(2000)	NULL
,	PRIMARY	KEY	(RowNo, Code)
)

CREATE	TABLE	#RepoStoreXML_1C_Data
(	[No]		TRowId		PRIMARY	KEY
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

CREATE	TABLE	#PreData_A0
(	RowNo			TFlag		NOT NULL
,	Code			TCode		NOT NULL
,	[Value]			varchar(2000)	NULL
,	PRIMARY	KEY	(RowNo, Code)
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

CREATE	TABLE	#Errors
(	DutyNo		TRowId		IDENTITY
,	[No]		TRowId		NOT NULL
,	ErrLevel	TRowId		NOT NULL
,	Info		TInfo		NOT NULL	
,
)
CREATE CLUSTERED INDEX #IErrors		ON #Errors (No)

CREATE	TABLE	#TempErrors
(	ErrorId		TRowId		NOT NULL
,	DutyNo		TRowId		NOT NULL	
,
)

---------------------------------------------------------------------------------------------------
SELECT	TOP 1
	@A010		= A010
,	@ReportDate	= ReportDate
,	@D2		= DateInto
,	@D1		= DateFrom
FROM	dbo.sv_RepoXMLFiles
WHERE	Id		= @XMLFileId

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

SET	@ReportDateTxt	     = CONVERT(VarChar(10),DateAdd(day,@ReportDate,''),112)

EXEC	@Issue			= dbo.Sc_GetSelfInfo
		@BankCode		= @BankCode	OUT
	,	@BranchId		= @SelfBranchId	OUT	-- Id подразделения, которому принадлежит база
	,	@StateCode		= @SelfState	OUT		
	,	@ClientId		= @SelfClientId	OUT

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

---------------------------------------------------------------------------------------------------
INSERT	INTO	#PreData_1C
(	RowNo
,	Code
,	[Value]
)
SELECT	r.RowNo
,	r.Code
,	r.[Value]
FROM	dbo.sv_RepoXMLData	AS r	(FORCESEEK)
WHERE	r.[Status]	= 1
AND	r.XMLFileId	= @XMLFileId

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN


INSERT	INTO	#RepoStoreXML_1C_Data
(	[No]	
,	EKP
,	D060_1
,	F006	
,	D060_2	
,	Q007_1	
,	Q007_2	
,	K025	
,	Q001	
)
SELECT	y.RowNo
,	y.EKP
,	y.D060_1
,	y.F006	
,	y.D060_2	
,	y.Q007_1	
,	y.Q007_2	
,	y.K025	
,	y.Q001	
FROM	#PreData_1C	AS x
PIVOT	(	MAX(x.[Value])  
		FOR x.Code IN  ([EKP],[D060_1],[F006],[D060_2],[Q007_1],[Q007_2],[K025],[Q001])
	)		AS y

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN
--Контроль файла 1CX
--
--Технологічний контроль (первинний на рівні XSD-схеми)
--1. Перевірка належності значень параметрів до відповідних довідників.
--2. Контроль на дублюючі записи. Перевірка на відсутність більше одного запису з однаковими значеннями EKP (ID показника), D060_1 (код платіжної системи), F006 (код виду (типу) картки), D060_2 (назва платіжної системи з якою можливе суміщення іншої платіжної системи), НРП K025 (перші шість або вісім цифр банківського ідентифікаційного номера емітента електронного платіжного засобу).
--3. Значення параметра F006 (код виду (типу) картки) не повинно дорівнювати “9, A, B, C, D, E, #”.
-- 
--Логічний контроль (вторинний):
--1. Значення НРП Q007_1 (дата початку емісії), K025 (банківський ідентифікаційний номер емітента електронного платіжного засобу), Q001 (назва виду електронного платіжного засобу) заповнюються обов’язково. При недотриманні умови надається повідомлення: “Вказано не всі параметри. Для аналізу:  D060_1=... F006=... D060_2=... ”.
--2. Здійснюється перевірка правильності надання коду платіжної системи (D060_1). Параметр D060_1 має дорівнювати "00" або поле PS_KIND довідника D060 має дорівнювати значенню "3". При недотриманні умови надається повідомлення: "Помилковий код платіжної системи. Для аналізу: D060_1=... D060_2=...".
--3. Здійснюється перевірка правильності надання коду суміжної платіжної системи (D060_2). Параметр D060_2 має дорівнювати "#" або поле PS_KIND довідника D060 має дорівнювати значенню "3". При недотриманні умови надається повідомлення: "Помилковий код суміжної платіжної системи. Для аналізу: D060_1=... D060_2=...".
--4. Здійснюється перевірка правильності надання коду суміжної платіжної системи (D060_2). Якщо параметр D060_1=00 (Без платіжної системи), то параметр D060_2 має дорівнювати "#". При недотриманні умови надається повідомлення: "Помилковий код суміжної платіжної системи. Для аналізу: D060_1=... D060_2=...".
--
--Логічний контроль між показниками файлів 1CX та A0X (вторинний)
--1. Перевірка даних файла 1CX з даними файла A0X. Перевірка здійснюється, якщо файли мають однакову звітну дату та отримані НБУ:
--1.1 Якщо файл A0X не отримано НБУ, надається повідомлення: “Відсутні дані файла A0X для порівняння, перевірка буде здійснена при поданні файла A0X”. Помилка не є критичною.
--1.2 Якщо файл A0X отримано НБУ, здійснюється така перевірка:
--1.2.1 Здійснюється перевірка правильності надання показника. Має бути надано показник AA0004>0 в розрізі значень коду виду носія інформації (типу картки) (F006≠9, A, B, C, D, E, #), значень коду платіжної системи (D060≠#) та значень коду суміжної платіжної системи (D060_2). При недотриманні умови надається повідомлення: "Якщо надано інформацію про емісію електронних платіжних засобів, то має бути надано електронні платіжні засоби, за якими були видаткові операції (AA0004 більше 0). Для аналізу: D060_1=... D060_2=... F006=... ". Помилка не є критичною.


INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Технол. контроль. 1. Параметр не відповідає довіднику D060' 
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	D060_1	NOT IN	(SELECT D060 FROM xKL_D060 WHERE @ReportDate-1	BETWEEN DATEB AND DATEE)
OR	D060_2	NOT IN	(SELECT D060 FROM xKL_D060 WHERE @ReportDate-1	BETWEEN DATEB AND DATEE)

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Технол. контроль. 1. Параметр не відповідає довіднику F006' 
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	F006	NOT IN	(SELECT F006 FROM xKOD_F006 WHERE @ReportDate-1	BETWEEN DATEB AND DATEE)

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)	
SELECT	[No]
,	2
,	'Тех. контроль. 2. Перевірка на відсутність більше одного запису з однаковими значеннями EKP, D060_1, F006, D060_2, НРП K025'
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	EXISTS	(
		SELECT 1
		FROM	#RepoStoreXML_1C_Data	x1
		WHERE	x1.EKP		=	x.EKP
		AND	x1.D060_1	=	x.D060_1
		AND	x1.F006		=	x.F006
		AND	x1.D060_2	=	x.D060_2
		AND	x1.K025		=	x.K025
		AND	x1.[No]		<>	x.[No]
		)
IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Технол. контроль. 3. Значення параметра F006 (код виду (типу) картки) не повинно дорівнювати 9, A, B, C, D, E, #' 
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	F006	IN	('#','9','A','B','C','D','E')

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	
	[No]
,	2					
,	'Лог. контроль(втор.). 1. Вказано не всі параметри. Для аналізу: D060_1='+ISNULL(x.D060_1,'')+' F006='+ISNULL(x.F006,'')+' D060_2='+ISNULL(x.D060_2,'')
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	(
	ISNULL(Q007_1,'')	=	''
	OR
	ISNULL(Q001,'')		=	''
	OR
	ISNULL(K025,'')		=	''
	)	
		
IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Лог. контроль(втор.). 2. Помилковий код платіжної системи. Для аналізу: D060_1='+x.D060_1+' D060_2='+x.D060_2
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	D060_1	NOT IN	(SELECT D060 FROM xKL_D060 WHERE PS_Kind = '3' AND @ReportDate-1	BETWEEN DATEB AND DATEE  UNION SELECT '00')

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Лог. контроль(втор.). 3. Помилковий код суміжної платіжної системи. Для аналізу: EKP='+x.EKP+' D060_1='+x.D060_1+' D060_2='+x.D060_2
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	D060_2	NOT IN	(SELECT D060 FROM xKL_D060 WHERE PS_Kind = '3' AND @ReportDate-1	BETWEEN DATEB AND DATEE UNION SELECT '#')

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	#Errors
(	[No]
,	ErrLevel
,	Info
)
SELECT	[No]
,	2
,	'Лог. контроль(втор.). 4. Помилковий код суміжної платіжної системи. Для аналізу: EKP='+x.EKP+' D060_1='+x.D060_1+' D060_2='+x.D060_2
FROM	#RepoStoreXML_1C_Data	AS x
WHERE	D060_1	=	'00'
AND	D060_2	<>	'#'

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	'A0'
AND	ReportDate		=	@ReportDate
AND	InputKind		=	2
AND	CheckState & 0x1	=	0 
ORDER BY 
	[No]	DESC

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	'A0'
AND	ReportDate		=	@ReportDate
AND	InputKind		=	1
AND	CheckState & 0x1	=	0 
AND	@FileIdA0		IS	NULL
ORDER BY 
	[No]	DESC

SELECT	TOP 1
	@FileIdA0	=	Id
FROM	dbo.RepoXMLFiles
WHERE	A010			=	'A0'
AND	ReportDate		=	@ReportDate
AND	InputKind		=	0
AND	CheckState & 0x1	=	0 
AND	@FileIdA0		IS	NULL
ORDER BY 
	[No]	DESC

IF	@FileIdA0	IS	NULL
BEGIN
	INSERT	INTO	#Errors
	(	[No]
	,	ErrLevel
	,	Info
	)
	SELECT	MIN([No])
	,	1
	,	'Лог. контроль(втор.)(1С-A0). 1.1. Відсутні дані файла А0X для порівняння, перевірка буде здійснена при поданні файла А0X'
	FROM	#RepoStoreXML_1C_Data	AS	x
	         
	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN
END	ELSE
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

	INSERT	INTO	#Errors
	(	[No]
	,	ErrLevel
	,	Info
	)
	SELECT	
		[No]
	,	1
	,	LEFT('Лог. контроль(втор.)(1С-A0). 1.2.1.Якщо надано інф-ю про еміс. ЕПС (A1С004), то має бути надано ЕПС, за якими були вид. оп-ії (AА0004>0). Для аналізу: D060_1='+x.D060_1+' D060_2='+x.D060_2+' F006='+x.F006,240)
	FROM	#RepoStoreXML_1C_Data	AS x
	WHERE	x.EKP			=	'A1C004'
	AND	x.F006			NOT IN	('#','9','A','B','C','D','E')
	AND	ISNULL(x.Q007_2,'')	=	''
	AND	x.D060_1		<>	'#'	
	AND	NOT EXISTS	(
				SELECT 1
				FROM	#RepoStoreXML_A0_Data	x1
				WHERE	x1.EKP		=	'AA0004'
				AND	x1.D060		=	x.D060_1
				AND 	x1.F006		=	x.F006
				AND	x1.D060_2	=	x.D060_2
				)

	IF	@@ERROR	<> 0
		GOTO	ERR_TRAN

END	

INSERT	INTO	dbo.RepoXMLErrors
(	DutyNo
,	Info
,	ErrLevel
)
OUTPUT	INSERTED.DutyNo
,	INSERTED.Id
INTO	#TempErrors
(	DutyNo
,	ErrorId
)
SELECT	DutyNo
,	Info
,	ErrLevel
FROM	#Errors
ORDER	BY
	ErrLevel
,	[No]

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

INSERT	INTO	dbo.RepoXMLErrorLinks
(	XMLFileId
,	ErrorId
,	RowNo
)
SELECT	@XMLFileId
,	te.ErrorId
,	e.[No]
FROM	#Errors		AS e
JOIN	#TempErrors	AS te
	ON	te.DutyNo	= e.DutyNo

IF	@@ERROR	<> 0
	GOTO	ERR_TRAN

EXITSTAT:
	RETURN 1

ERR_TRAN:
	RAISERROR( '* Ошибка построения отчета!', 16, -1 )
	RETURN 0
END
GO

GRANT	EXECUTE
ON	dbo.sc_RepoXML_Check_1C
TO	sc_Servers
GO


