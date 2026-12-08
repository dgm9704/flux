<xsl:transform version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
	xmlns:exsl="http://exslt.org/common" xmlns:func="http://exslt.org/functions"
	xmlns:str="http://exslt.org/strings" xmlns:my="http://example.org/my"
	xmlns:date="http://exslt.org/dates-and-times"
	exclude-result-prefixes="my"
	extension-element-prefixes="func str exsl date">

	<xsl:output indent="yes" method="xml" />
	<xsl:variable name="eeacountrycodes" select="document('lookup/eea-countries.xml')/codes/code" />
	<xsl:variable name="countrycodes" select="document('lookup/iso-3166-1.xml')/codes/code" />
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

	<xsl:template match="RptgPrd/FrDt">
		<xsl:if test="date:day-in-month(.) != 1">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-001'" />
				<xsl:with-param name="context" select="." />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<xsl:template match="RptgPrd/ToDt">
		<xsl:variable name="date" select="." />
		<xsl:choose>
			<xsl:when test="date:time($date) != ''">
				<xsl:call-template name="CSDR7Error">
					<xsl:with-param name="code" select="'MSF-002'" />
					<xsl:with-param name="context" select="." />
				</xsl:call-template>
			</xsl:when>
			<xsl:otherwise>
				<xsl:variable name="monthadded" select="date:add($date, 'P1M')" />
				<xsl:variable name="firstofnext"
					select="concat(date:year($monthadded),'-',str:align(date:month-in-year($monthadded),'00', 'right'),'-01')" />
				<xsl:variable name="lastofmonth" select="date:add($firstofnext,'-P1D')" />
				<xsl:if test="$date != $lastofmonth">
					<xsl:call-template name="CSDR7Error">
						<xsl:with-param name="code" select="'MSF-003'" />
						<xsl:with-param name="context" select="." />
					</xsl:call-template>
				</xsl:if>
			</xsl:otherwise>
		</xsl:choose>
	</xsl:template>

	<!-- MSF-004 requires filename -->

	<!-- MSF-005 requires lookup -->

	<!-- MSF-006 requires LEI check -->

	<!-- MSF-007 requires lookup -->

	<!-- MSF-008 requires lookup -->

	<!-- MSF-009 requires lookup -->

	<!-- MSF-010 requires lookup -->

	<xsl:template match="MnthlyAggt/Ttl">
		<xsl:if test="Sttld/Vol + Faild/Vol != Ttl/Vol ">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-011'" />
				<xsl:with-param name="context" select="Ttl/Vol|Sttld/Vol|Faild/Vol" />
			</xsl:call-template>
		</xsl:if>
		<xsl:if test="Faild/Vol div Ttl/Vol != FaildRate/Vol">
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
		<xsl:if test="Faild/Val div Ttl/Val != FaildRate/Val">
			<xsl:call-template name="CSDR7Error">
				<xsl:with-param name="code" select="'MSF-014'" />
				<xsl:with-param name="context" select="Faild/Val|Ttl/Val|FaildRate/Val" />
			</xsl:call-template>
		</xsl:if>
	</xsl:template>

	<!-- MSF-015 requires LEI check -->

	<!-- MSF-016 requires lookup -->

	<xsl:template match="text()|@*">
		<!-- <xsl:value-of select="."/> -->
	</xsl:template>

</xsl:transform>