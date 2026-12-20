<xsl:transform version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:exsl="http://exslt.org/common"
	xmlns:func="http://exslt.org/functions"
	xmlns:str="http://exslt.org/strings"
	xmlns:my="http://example.org/my"
	xmlns:date="http://exslt.org/dates-and-times"
	xmlns:math="http://exslt.org/math"
	exclude-result-prefixes="my"
	extension-element-prefixes="func str exsl date math">

	<xsl:output indent="yes" method="xml" />
	<xsl:variable name="eeacountrycodes" select="document('lookup/eea-countries.xml')/codes/code" />
	<xsl:variable name="countrycodes" select="document('lookup/iso-3166-1.xml')/codes/code" />
	<xsl:variable name="currencycodes" select="document('lookup/iso-4217.xml')/codes/code" />
	<xsl:include href="common.xslt" />

	<xsl:variable name="csdr7validations" select="document('lookup/csdr7-validations.xml')" />

	<xsl:key name="validationlookup" match="rule" use="error_code" />

	<xsl:template name="CSDR7Error">
		<xsl:param name="code" />
		<xsl:param name="context" />
		<error>
			<code>
				<xsl:value-of select="$code" />
			</code>
			<xsl:for-each select="$csdr7validations">
				<xsl:for-each select="key('validationlookup', $code)">
					<control>
						<xsl:value-of select="control" />
					</control>
					<message>
						<xsl:value-of select="error_message" />
					</message>
				</xsl:for-each>
			</xsl:for-each>
			<context>
				<xsl:for-each select="exsl:node-set($context)">
					<field>
						<name>
							<xsl:call-template name="path" />
						</name>
						<value>
							<xsl:value-of select="." />
						</value>
					</field>
				</xsl:for-each>
			</context>
		</error>
	</xsl:template>

	<xsl:template match="*" mode="strip">
		<xsl:element name="{local-name()}">
			<xsl:apply-templates select="@*|node()" mode="strip" />
		</xsl:element>
	</xsl:template>

	<xsl:template match="@*" mode="strip">
		<xsl:copy />
	</xsl:template>

	<xsl:template match="text()|comment()|processing-instruction()"
		mode="strip">
		<xsl:copy />
	</xsl:template>

	<xsl:template match="/">
		<xsl:variable name="clean">
			<xsl:apply-templates select="*" mode="strip" />
		</xsl:variable>

		<result>
			<xsl:apply-templates select="exsl:node-set($clean)/*" />
		</result>
	</xsl:template>

	<xsl:template match="SttlmFlsMnthlyRpt/RptHdr/RptgPrd">
		<xsl:if test="date:day-in-month(FrDt) != 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-001'" />
				<xsl:with-param name="context" select="FrDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="date" select="ToDt" />
		<xsl:variable name="monthadded" select="date:add($date, 'P1M')" />
		<xsl:variable name="firstofnext"
			select="concat(date:year($monthadded),'-',str:align(date:month-in-year($monthadded),'00', 'right'),'-01')" />
		<xsl:variable name="lastofmonth" select="date:add($firstofnext,'-P1D')" />

		<xsl:if test="ToDt != $lastofmonth">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-002'" />
				<xsl:with-param name="context" select="ToDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="date:year(ToDt) != date:year(FrDt) or date:month-in-year(ToDt) != date:month-in-year(FrDt)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-003'" />
				<xsl:with-param name="context" select="ToDt|FrDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="current" select="translate(substring(date:date(), 1, 10), '-', '')" />
		<xsl:variable name="from" select="translate(FrDt, '-', '')" />
		<xsl:variable name="to" select="translate(ToDt, '-', '')" />
		<xsl:if test="($from &gt; $current) or ($to &gt; $current)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-098'" />
				<xsl:with-param name="context" select=" exsl:node-set(substring(date:date(), 1, 10)) | FrDt | ToDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="cutoffdate" select="date:date('2022-01-31')" />
		<xsl:variable name="cutoff" select="translate($cutoffdate,'-','')" />
		<xsl:if test="($to &lt; $cutoff)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-099'" />
				<xsl:with-param name="context" select="exsl:node-set($cutoffdate) | ToDt" />
			</xsl:call-template>
		</xsl:if>


	</xsl:template>

	<xsl:template match="SttlmFlsMnthlyRpt/RptHdr/SctiesSttlmSys">
		<xsl:if test="not(my:ISO17442(LEI))">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-006'" />
				<xsl:with-param
					name="context"
					select="LEI" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<!-- MSF-004 requires filename -->

	<!-- MSF-005 requires external information -->

	<!-- MSF-007 requires external information -->

	<!-- MSF-008 requires external information -->

	<!-- MSF-009 requires external information -->

	<!-- MSF-010 requires external information -->


	<xsl:template match="MnthlyAggt">

		<xsl:if test="Ttl/Sttld/Vol != sum(FlsPerCcy/Data/Sttld/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-040'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Vol|FlsPerCcy/Data/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Vol != sum(FlsPerCcy/Data/Faild/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-041'" />
				<xsl:with-param name="context" select="Ttl/Faild/Vol|FlsPerCcy/Data/Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Sttld/Val != sum(FlsPerCcy/Data/Sttld/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-044'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Val|FlsPerCcy/Data/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Val != sum(FlsPerCcy/Data/Faild/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-045'" />
				<xsl:with-param name="context" select="Ttl/Faild/Val|FlsPerCcy/Data/Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Sttld/Vol != sum(FlsPerFinInstrmTp//Data/Sttld/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-049'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Vol|FlsPerFinInstrmTp//Data/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Vol = sum(FlsPerFinInstrmTp//Data/Faild/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-050'" />
				<xsl:with-param name="context" select="Ttl/Faild/Vol|FlsPerFinInstrmTp//Data/Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Sttld/Val != sum(FlsPerFinInstrmTp//Data/Sttld/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-053'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Val|FlsPerFinInstrmTp//Data/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Val != sum(FlsPerFinInstrmTp//Data/Faild/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-054'" />
				<xsl:with-param name="context" select="Ttl/Faild/Val|FlsPerFinInstrmTp//Data/Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Sttld/Vol != sum(FlsPerTxTp//Data/Sttld/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-062'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Vol|FlsPerTxTp//Data/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Vol = sum(FlsPerTxTp//Data/Faild/Vol)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-063'" />
				<xsl:with-param name="context" select="Ttl/Faild/Vol|FlsPerTxTp//Data/Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Sttld/Val != sum(FlsPerTxTp//Data/Sttld/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-066'" />
				<xsl:with-param name="context" select="Ttl/Sttld/Val|FlsPerTxTp//Data/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Ttl/Faild/Val != sum(FlsPerTxTp//Data/Faild/Val)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-067'" />
				<xsl:with-param name="context" select="Ttl/Faild/Val|FlsPerTxTp//Data/Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="MnthlyAggt/Ttl">
		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol ">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-011'" />
				<xsl:with-param name="context" select="Ttl/Vol|Sttld/Vol|Faild/Vol" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-012'" />
				<xsl:with-param name="context" select="Faild/Vol|Ttl/Vol|FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="Sttld/Val + Faild/Val != Ttl/Val ">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-013'" />
				<xsl:with-param name="context" select="Ttl/Val|Sttld/Val|Faild/Val" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-014'" />
				<xsl:with-param name="context" select="Faild/Val|Ttl/Val|FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<xsl:template match="PtcptInFail/*/LEI">
		<xsl:variable
			name="lei"
			select="." />

		<xsl:if test="not(my:ISO17442($lei))">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-015'" />
				<xsl:with-param
					name="context"
					select="." />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<!-- MSF-016 requires external information -->

	<xsl:template match="PtcptInFail/HghstInVol">
		<xsl:variable
			name="lei"
			select="LEI" />
		<xsl:if test="count(../HghstInVol[LEI = $lei]) &gt; 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-017'" />
				<xsl:with-param
					name="context"
					select="LEI|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Vol + Aggt/Faild/Vol != Aggt/Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-018'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Vol|Aggt/Faild/Vol|Aggt/Ttl/Vol|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Vol * 100 div Aggt/Ttl/Vol != Aggt/FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-019'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Vol|Aggt/Ttl/Vol|Aggt/FaildRate/Vol|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Val + Aggt/Faild/Val != Aggt/Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-020'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Val|Aggt/Faild/Val|Aggt/Ttl/Val|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Val * 100 div Aggt/Ttl/Val != Aggt/FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-021'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Val|Aggt/Ttl/Val|Aggt/FaildRate/Val|Rank" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<xsl:template match="PtcptInFail">

		<xsl:if test="count(HghstInVol/Rank) != count(HghstInVol/Rank[not(. = preceding::Rank)])">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-022'" />
				<xsl:with-param
					name="context"
					select="HghstInVol/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-023">
			<xsl:for-each select="HghstInVol/Rank">
				<xsl:sort select="." data-type="number" />
				<xsl:if test=". != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="contains($MSF-023, 'true')">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-023'" />
				<xsl:with-param
					name="context"
					select="HghstInVol/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-024">
			<xsl:for-each select="HghstInVol">
				<xsl:sort select="Aggt/FaildRate/Vol" data-type="number" order="descending" />
				<xsl:sort select="LEI" data-type="text" />
				<xsl:if test="Rank != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="$MSF-024 != ''">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-024'" />
				<xsl:with-param
					name="context"
					select="HghstInVol/Aggt/FaildRate/Vol|HghstInVol/LEI|HghstInVol/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-025">
			<xsl:if test="count(HghstInVol) &gt; 10">
				<xsl:variable name="entry10" select="HghstInVol[Rank = 10]/Aggt/FaildRate/Vol" />
				<xsl:for-each select="HghstInVol[Rank &gt; 10]">
					<xsl:if test="Aggt/FaildRate/Vol != $entry10">true</xsl:if>
				</xsl:for-each>
			</xsl:if>
		</xsl:variable>

		<xsl:if test="$MSF-025 != ''">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-025'" />
				<xsl:with-param
					name="context"
					select="HghstInVol[Rank &gt; 9]/Rank|HghstInVol[Rank &gt; 9]/Aggt/FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>


		<xsl:if test="count(HghstInVal/Rank) != count(HghstInVal/Rank[not(. = preceding::Rank)])">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-031'" />
				<xsl:with-param
					name="context"
					select="HghstInVal/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-032">
			<xsl:for-each select="HghstInVal/Rank">
				<xsl:sort select="." data-type="number" />
				<xsl:if test=". != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="contains($MSF-032, 'true')">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-032'" />
				<xsl:with-param
					name="context"
					select="HghstInVal/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-033">
			<xsl:for-each select="HghstInVal">
				<xsl:sort select="Aggt/FaildRate/Val" data-type="number" order="descending" />
				<xsl:sort select="LEI" data-type="text" />
				<xsl:if test="Rank != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="$MSF-033 != ''">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-033'" />
				<xsl:with-param
					name="context"
					select="HghstInVal/Aggt/FaildRate/Val|HghstInVal/LEI|HghstInVal/Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="MSF-034">
			<xsl:if test="count(HghstInVal) &gt; 10">
				<xsl:variable name="entry10" select="HghstInVal[Rank = 10]/Aggt/FaildRate/Val" />
				<xsl:for-each select="HghstInVal[Rank &gt; 10]">
					<xsl:if test="Aggt/FaildRate/Val != $entry10">true</xsl:if>
				</xsl:for-each>
			</xsl:if>
		</xsl:variable>

		<xsl:if test="$MSF-034 != ''">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-034'" />
				<xsl:with-param
					name="context"
					select="HghstInVal[Rank &gt; 9]/Rank|HghstInVal[Rank &gt; 9]/Aggt/FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="PtcptInFail/HghstInVal">
		<xsl:variable
			name="lei"
			select="LEI" />
		<xsl:if test="count(../HghstInVol[LEI = $lei]) &gt; 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-026'" />
				<xsl:with-param
					name="context"
					select="LEI|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Vol + Aggt/Faild/Vol != Aggt/Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-027'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Vol|Aggt/Faild/Vol|Aggt/Ttl/Vol|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Vol * 100 div Aggt/Ttl/Vol != Aggt/FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-028'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Vol|Aggt/Ttl/Vol|Aggt/FaildRate/Vol|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Sttld/Val + Aggt/Faild/Val != Aggt/Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-029'" />
				<xsl:with-param
					name="context"
					select="Aggt/Sttld/Val|Aggt/Faild/Val|Aggt/Ttl/Val|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Aggt/Faild/Val * 100 div Aggt/Ttl/Val != Aggt/FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-030'" />
				<xsl:with-param
					name="context"
					select="Aggt/Faild/Val|Aggt/Ttl/Val|Aggt/FaildRate/Val|Rank" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="this" select="./Aggt" />

		<xsl:for-each select="../HghstInVol[LEI = $lei]/Aggt">
			<xsl:if test="not(
				Sttld/Vol = $this/Sttld/Vol and 
				Sttld/Val = $this/Sttld/Val and 
				Faild/Vol = $this/Faild/Vol and 
				Faild/Val = $this/Faild/Val and 
				Ttl/Vol = $this/Ttl/Vol and 
				Ttl/Val = $this/Ttl/Val and 
				FaildRate/Vol = $this/FaildRate/Vol and 
				FaildRate/Val = $this/FaildRate/Val)" />
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-035'" />
				<xsl:with-param
					name="context"
					select="$lei|../LEI" />
			</xsl:call-template>
		</xsl:for-each>

	</xsl:template>

	<!-- MSF-036 requires external information -->

	<!-- MSF-037 seems weird? -->

	<xsl:template match="FlsPerCcy/Data">
		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol ">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-038'" />
				<xsl:with-param name="context" select="Ttl/Vol|Sttld/Vol|Faild/Vol" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-039'" />
				<xsl:with-param name="context" select="Faild/Vol|Ttl/Vol|FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Sttld/Val + Faild/Val != Ttl/Val ">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-042'" />
				<xsl:with-param name="context" select="Ttl/Val|Sttld/Val|Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-043'" />
				<xsl:with-param name="context" select="Faild/Val|Ttl/Val|FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<xsl:template match="FlsPerFinInstrmTp//Data">
		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-047'" />
				<xsl:with-param name="context" select="Ttl/Vol|Sttld/Vol|Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-048'" />
				<xsl:with-param name="context" select="Faild/Vol|Ttl/Vol|FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Sttld/Val + Faild/Val != Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-051'" />
				<xsl:with-param name="context" select="Ttl/Val|Sttld/Val|Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-052'" />
				<xsl:with-param name="context" select="Faild/Val|Ttl/Val|FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="SctiesInFail">

		<xsl:variable name="MSF-056">
			<xsl:for-each select="HghstInVol/Rank">
				<xsl:sort select="." data-type="number" />
				<xsl:if test=". != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="contains($MSF-056, 'true')">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-056'" />
				<xsl:with-param
					name="context"
					select="HghstInVol/Rank" />
			</xsl:call-template>

		</xsl:if>

		<xsl:variable name="MSF-058">
			<xsl:for-each select="HghstInVal/Rank">
				<xsl:sort select="." data-type="number" />
				<xsl:if test=". != position()">true</xsl:if>
			</xsl:for-each>
		</xsl:variable>

		<xsl:if test="contains($MSF-058, 'true')">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-058'" />
				<xsl:with-param
					name="context"
					select="HghstInVal/Rank" />
			</xsl:call-template>

		</xsl:if>


		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="SctiesInFail/HghstInVol">
		<xsl:variable
			name="isin"
			select="FinInstrmId/ISIN" />
		<xsl:if test="count(../HghstInVol/FinInstrmId[ISIN = $isin]) &gt; 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-055'" />
				<xsl:with-param
					name="context"
					select="$isin" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<xsl:template match="SctiesInFail/HghstInVal">
		<xsl:variable
			name="isin"
			select="FinInstrmId/ISIN" />
		<xsl:if test="count(../HghstInVal/FinInstrmId[ISIN = $isin]) &gt; 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'MSF-057'" />
				<xsl:with-param
					name="context"
					select="$isin" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<xsl:template match="FlsPerTxTp//Data">

		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-060'" />
				<xsl:with-param name="context" select="Ttl/Vol|Sttld/Vol|Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-061'" />
				<xsl:with-param name="context" select="Faild/Vol|Ttl/Vol|FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Sttld/Val + Faild/Val != Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-064'" />
				<xsl:with-param name="context" select="Ttl/Val|Sttld/Val|Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-065'" />
				<xsl:with-param name="context" select="Faild/Val|Ttl/Val|FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="DalyData">
		<xsl:variable name="date" select="translate(RptgDt, '-', '')" />
		<xsl:variable name="from" select="translate(../RptHdr/RptgPrd/FrDt, '-', '')" />
		<xsl:variable name="to" select="translate(../RptHdr/RptgPrd/ToDt, '-', '')" />
		<xsl:if test="($date &lt; $from) or ($date &gt; $to)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-068'" />
				<xsl:with-param name="context" select="RptgDt|../RptHdr/RptgPrd/FrDt|../RptHdr/RptgPrd/ToDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="DalyData//Data[FaildScties]">

		<xsl:if test="FaildScties/Data/Sttld/Vol != FaildCsh/Data/Sttld/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-069'" />
				<xsl:with-param name="context" select="FaildScties/Data/Sttld/Vol|FaildCsh/Data/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildScties/Data/Sttld/Val != FaildCsh/Data/Sttld/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-070'" />
				<xsl:with-param name="context" select="FaildScties/Data/Sttld/Val|FaildCsh/Data/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildScties/Data/Ttl/Vol != FaildCsh/Data/Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-071'" />
				<xsl:with-param name="context" select="FaildScties/Data/Ttl/Vol|FaildCsh/Data/Ttl/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildScties/Data/Ttl/Val != FaildCsh/Data/Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-072'" />
				<xsl:with-param name="context" select="FaildScties/Data/Ttl/Val|FaildCsh/Data/Ttl/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildScties/Data/Sttld/Vol + FaildCsh/Data/Faild/Vol + FaildCsh/Data/Faild/Vol != FaildCsh/Data/Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-074'" />
				<xsl:with-param name="context" select="FaildScties/Data/Sttld/Vol | FaildCsh/Data/Faild/Vol | FaildCsh/Data/Faild/Vol | FaildCsh/Data/Ttl/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildScties/Data/Sttld/Val + FaildCsh/Data/Faild/Val + FaildCsh/Data/Faild/Val != FaildScties/Data/Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-076'" />
				<xsl:with-param name="context" select="FaildScties/Data/Sttld/Val | FaildCsh/Data/Faild/Val | FaildCsh/Data/Faild/Val | FaildScties/Data/Ttl/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildCsh/Data/Sttld/Vol + FaildCsh/Data/Faild/Vol + FaildScties/Data/Faild/Vol != FaildCsh/Data/Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-078'" />
				<xsl:with-param name="context" select="FaildCsh/Data/Sttld/Vol | FaildCsh/Data/Faild/Vol | FaildScties/Data/Faild/Vol | FaildCsh/Data/Ttl/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="FaildCsh/Data/Sttld/Val + FaildCsh/Data/Faild/Val + FaildScties/Data/Faild/Val != FaildCsh/Data/Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-080'" />
				<xsl:with-param name="context" select="FaildCsh/Data/Sttld/Val | FaildCsh/Data/Faild/Val | FaildScties/Data/Faild/Val | FaildCsh/Data/Ttl/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:apply-templates />

	</xsl:template>

	<xsl:template match="FaildScties/Data">

		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-075'" />
				<xsl:with-param name="context" select="Faild/Vol | Ttl/Vol | FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-077'" />
				<xsl:with-param name="context" select="Faild/Val | Ttl/Val | FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<xsl:template match="FaildCsh/Data">

		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-079'" />
				<xsl:with-param name="context" select="Faild/Vol | Ttl/Vol | FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-081'" />
				<xsl:with-param name="context" select="Faild/Val | Ttl/Val | FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<xsl:template match="SttlmFlsMnthlyRpt">

		<xsl:if test="sum(DalyData//Faild/Vol) != MnthlyAggt/Ttl/Faild/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-082'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//Faild/Vol)) | MnthlyAggt/Ttl/Faild/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="sum(DalyData//FaildScties/Data/Sttld/Vol) != MnthlyAggt/Ttl/Sttld/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-083'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//FaildScties/Data/Sttld/Vol)) | MnthlyAggt/Ttl/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="sum(DalyData//FaildCsh/Data/Sttld/Vol) != MnthlyAggt/Ttl/Sttld/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-083'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//FaildCsh/Data/Sttld/Vol)) | MnthlyAggt/Ttl/Sttld/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="sum(DalyData//Faild/Val) != MnthlyAggt/Ttl/Faild/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-084'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//Faild/Val)) | MnthlyAggt/Ttl/Faild/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="sum(DalyData//FaildScties/Data/Sttld/Val) != MnthlyAggt/Ttl/Sttld/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-085'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//FaildScties/Data/Sttld/Val)) | MnthlyAggt/Ttl/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="sum(DalyData//FaildCsh/Data/Sttld/Val) != MnthlyAggt/Ttl/Sttld/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-085'" />
				<xsl:with-param name="context" select="exsl:node-set(sum(DalyData//FaildCsh/Data/Sttld/Val)) | MnthlyAggt/Ttl/Sttld/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="root" select="." />
		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildScties/Data/Sttld/Vol)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Sttld/Vol" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-086'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildCsh/Data/Sttld/Vol)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Sttld/Vol" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-086'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//Faild/Vol)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Faild/Vol" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-087'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildScties/Data/Sttld/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Sttld/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-088'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildCsh/Data/Sttld/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Sttld/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-088'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*">
			<xsl:variable name="instrument" select="name()" />
			<xsl:variable name="sum" select="sum(.//Faild/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerFinInstrmTp/*[name() = $instrument]/Data/Faild/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-089'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*/Data/*">
			<xsl:variable name="transactiontype" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildScties/Data/Sttld/Vol)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerTxTp/*[name() = $transactiontype]/Data/Sttld/Vol" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-090'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*/Data/*">
			<xsl:variable name="transactiontype" select="name()" />
			<xsl:variable name="sum" select="sum(.//Faild/Vol)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerTxTp/*[name() = $transactiontype]/Data/Faild/Vol" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-091'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*/Data/*">
			<xsl:variable name="transactiontype" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildScties/Data/Sttld/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerTxTp/*[name() = $transactiontype]/Data/Sttld/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-092'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*/Data/*">
			<xsl:variable name="transactiontype" select="name()" />
			<xsl:variable name="sum" select="sum(.//FaildCsh/Data/Sttld/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerTxTp/*[name() = $transactiontype]/Data/Sttld/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-092'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:for-each select="DalyData/DalyRcrd/*/Data/*">
			<xsl:variable name="transactiontype" select="name()" />
			<xsl:variable name="sum" select="sum(.//Faild/Val)" />
			<xsl:variable name="total" select="$root/MnthlyAggt/FlsPerTxTp/*[name() = $transactiontype]/Data/Faild/Val" />
			<xsl:if test="$sum != $total">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-093'" />
					<xsl:with-param name="context" select="exsl:node-set($sum) | $total" />
				</xsl:call-template>
			</xsl:if>
		</xsl:for-each>

		<xsl:apply-templates />

	</xsl:template>

	<!-- MSF-094 requires filename -->

	<!-- MSF-095 requires external information -->

	<!-- MSF-096 requires external information -->

	<!-- MSF-097 requires external information -->

	<xsl:template match="SttlmFlsAnlRpt/RptHdr/RptgPrd">

		<xsl:if test="date:day-in-month(FrDt) != 1 or date:month-in-year(FrDt) != 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'ASF-001'" />
				<xsl:with-param name="context" select="FrDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="date:day-in-month(ToDt) != 31 or date:month-in-year(ToDt) != 12">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'ASF-002'" />
				<xsl:with-param name="context" select="FrDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="current" select="translate(substring(date:date(), 1, 10), '-', '')" />
		<xsl:variable name="from" select="translate(FrDt, '-', '')" />
		<xsl:variable name="to" select="translate(ToDt, '-', '')" />
		<xsl:if test="($from &gt; $current) or ($to &gt; $current)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'ASF-019'" />
				<xsl:with-param name="context" select=" exsl:node-set(substring(date:date(), 1, 10)) | FrDt | ToDt" />
			</xsl:call-template>
		</xsl:if>

		<xsl:variable name="cutoffdate" select="date:date('2022-12-31')" />
		<xsl:variable name="cutoff" select="translate($cutoffdate,'-','')" />
		<xsl:if test="($to &lt; $cutoff)">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'ASF-020'" />
				<xsl:with-param name="context" select="exsl:node-set($cutoffdate) | ToDt" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<!-- ASF-003 requires filename -->
	<!-- ASF-004 requires external information -->

	<xsl:template match="SttlmFlsAnlRpt/RptHdr/SctiesSttlmSys">
		<xsl:if test="not(my:ISO17442(LEI))">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'ASF-005'" />
				<xsl:with-param
					name="context"
					select="LEI" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<!-- ASF-006 requires external information -->
	<!-- ASF-007 requires external information -->
	<!-- ASF-008 requires external information -->
	<!-- ASF-009 requires external information -->
	<!-- ASF-010 requires external information -->

	<xsl:template match="AnlAggt/Ttl">

		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'ASF-011'" />
				<xsl:with-param
					name="context"
					select="Sttld/Vol | Faild/Vol | Ttl/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Vol * 100 div Ttl/Vol != FaildRate/Vol">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'ASF-012'" />
				<xsl:with-param
					name="context"
					select="Faild/Vol | Ttl/Vol | FaildRate/Vol" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Sttld/Val + Faild/Val != Ttl/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'ASF-013'" />
				<xsl:with-param
					name="context"
					select="Sttld/Val | Faild/Val | Ttl/Val" />
			</xsl:call-template>
		</xsl:if>

		<xsl:if test="Faild/Val * 100 div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param
					name="code"
					select="'ASF-014'" />
				<xsl:with-param
					name="context"
					select="Faild/Val | Ttl/Val | FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>

	</xsl:template>

	<!-- ASF-015 requires filename -->
	<!-- ASF-016 requires external information -->
	<!-- ASF-017 requires external information -->
	<!-- ASF-018 requires external information -->

	<!-- ASF-021 requires external information -->
	<!-- ASF-022 requires external information -->
	<!-- ASF-023 requires external information -->
	<!-- ASF-024 requires external information -->
	<!-- ASF-025 requires external information -->
	<!-- ASF-026 requires external information -->

	<xsl:template match="text()|@*">
		<!-- <xsl:value-of select="."/> -->
	</xsl:template>

</xsl:transform>