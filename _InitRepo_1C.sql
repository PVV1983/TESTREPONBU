DECLARE	
	@Code		TVarCode	,
	@Flag		TFlag		,
	@RepoFlag	TFlag		


SET	@Code		= 'Repozitory'

SELECT	@RepoFlag	= Flag
FROM	GlobalParam
WHERE	OwnerId		= -1
AND	Code		= @Code
AND	Kind		= 0

IF	@@ROWCOUNT = 0	BEGIN

	SELECT	@RepoFlag	= ISNULL( max( Flag ), 0 ) + 1
	FROM	GlobalParam
	WHERE	OwnerId		= -1

	EXEC	dbo.sc_SetGlobalParam -1, @Code, 0, @RepoFlag, 0, 'Настройки репозитария', '', '', 1
END

/*
	Настройки для файла 1C
*/
SET	@Code		= 'File_1C'

SELECT	@Flag		= Flag
FROM	GlobalParam
WHERE	OwnerId		= @RepoFlag
AND	Code		= @Code
AND	Kind		= @RepoFlag

IF	@@ROWCOUNT = 0	BEGIN

	SELECT	@Flag		= ISNULL( max( Flag ), 0 ) + 1
	FROM	GlobalParam
	WHERE	OwnerId		= @RepoFlag

	EXEC	dbo.sc_SetGlobalParam @RepoFlag, @Code, @RepoFlag, @Flag, 0, 'Настройки для файла 1C', '', '', 1
END

EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'IsF006LikeA0'		,@Flag	,1	,0	,'Показник F006 як в А0'			,''	,'1 - як  в А0, 0 - без змін'		,	0x01
EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'DrillDownMode'	,@Flag	,1	,0	,'Построение расширенного протокола'			,''	,'1 - используется, 0 - не используется'	,	0x01
EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'UU'		,@Flag	,0	,0	,'Значение сегмента D060'			,'65;66;74;'	,'код платежной системы'		,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '100'		,@Flag	,0	,0	,'Значение показателя A1C001'			,'3;2;1;'	,'принциповий учасник ПС'		,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '200'		,@Flag	,0	,0	,'Значение показателя A1C002'			,'14282829;14282829;;','банк-спонсор'			,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '300'		,@Flag	,0	,0	,'Значение показателя A1C003'			,';2;1;'	,'власний ПЦ'				,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '300_K025'	,@Flag	,0	,0	,'Значение сегмента A1C003_K025'		,';14282829;;'	,'ЕГПРОУ ПЦ'				,	0
<<<<<<< HEAD
--EXEC	dbo.sc_SetGlobalParam @RepoFlag, '310'		,@Flag	,0	,0	,'Значение показателя A1C004'			,';;;;'		,'власний та стор. резидент'		,	0
--EXEC	dbo.sc_SetGlobalParam @RepoFlag, '320'		,@Flag	,0	,0	,'Значение показателя A1C005'			,'2;2;2;2;'		,'власний ПЦ'				,	0
--EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'A1C005_UU'	,@Flag	,0	,0	,'Значение сегмента A1C005_UU'			,'65;65;66;66;66;66;74;74;74;'				,'код платежной системы'			,	0
=======
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '310'		,@Flag	,0	,0	,'Значение показателя A1C004'			,';;;;'		,'власний та стор. резидент'		,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, '320'		,@Flag	,0	,0	,'Значение показателя A1C005'			,'2;2;2;2;'		,'власний ПЦ'				,	0
EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'A1C005_UU'	,@Flag	,0	,0	,'Значение сегмента A1C005_UU'			,'65;65;66;66;66;66;74;74;74;'				,'код платежной системы'			,	0
>>>>>>> posypayko/DEVSC-58294
--EXEC	dbo.sc_SetGlobalParam @RepoFlag, 'A1C005_Z272'	,@Flag	,0	,0	,'Значение показателя A1C005_Z272'		,'1;3;1;3;4;F;1;3;F;'					,'код вида оборудования'			,	0
GO