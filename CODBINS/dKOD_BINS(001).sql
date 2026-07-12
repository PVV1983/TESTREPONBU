-- KOD_BINS
IF	object_id( 'dbo.KOD_BINS' )	IS NOT NULL
	DROP	TABLE	dbo.KOD_BINS
GO

CREATE	TABLE	dbo.KOD_BINS
(	Id		TRowId		IDENTITY	CONSTRAINT I_KOD_BINS_Id	PRIMARY KEY	NONCLUSTERED
,	RefferId	TRowId		NULL		CONSTRAINT R_KOD_BINS_RefferId	REFERENCES	RefferParam(Id)	
							ON DELETE CASCADE		
,	Kind		TRowId		NOT NULL
,	Stamp		TimeStamp	NOT NULL

,	CODE_BINS	TCode		NULL
,	TYPE_CARDS	varchar( 1 )	NULL
,	Z230      	varchar( 2 )	NULL
,	Z230_ADD      	varchar( 2 )	NULL	
,	TXT		TInfo		NULL
,	DATA_O		varchar(10)	NULL	
,	DATA_C		varchar(10)	NULL	
,	DATA_M		varchar(10)	NULL	
,)

CREATE CLUSTERED INDEX I_KOD_BINS_Kind ON dbo.KOD_BINS( Kind, Id )
CREATE INDEX I_KOD_BINS_RefferId ON dbo.KOD_BINS( RefferId, Id )

GO

GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.KOD_BINS	TO sc_Servers, sc_SysOps, sc_Keepers, sc_Operators
GO

--	KOD_BINS	CODE_BINS         TXT
EXEC	dbo.ui_SetRefferOption	@RefferCode = 'KOD_BINS', @TypeFlag = 5, @Flag = 0
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'CODE_BINS', @Flag = 1
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'TYPE_CARDS', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'Z230', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'Z230_ADD', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'TXT', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'DATA_O', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'DATA_C', @Flag = 2
EXEC	dbo.ui_SetRefferList	@RefferCode = 'KOD_BINS', @ParamCode = 'DATA_M', @Flag = 2
GO
