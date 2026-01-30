;-------------------------------------------------
  ; Load ESMF scripts (EDGAR style)
  ;-------------------------------------------------
  load "$NCARG_ROOT/lib/ncarg/nclscripts/esmf/ESMF_regridding.ncl"
begin

  ;-------------------------------------------------
  ; Paths
  ;-------------------------------------------------
  inputDir   = "/scratch/leuven/378/vsc37824/LAI_regrid_project/LAI_subsets/LAI_CA_subset"
  outputDir  = "./regridded_LAI"
  targetFile = "$VSC_SCRATCH/SM_OL_9km/lis_input_9km.nc"

  system("mkdir -p " + outputDir)

  ;-------------------------------------------------
  ; Load LIS target grid (curvilinear)
  ;-------------------------------------------------
  fT = addfile(targetFile,"r")
  targetLat = fT->lat    ; 2D
  targetLon = fT->lon    ; 2D

  ;-------------------------------------------------
  ; Find all LAI NetCDF files recursively
  ;-------------------------------------------------
  files = systemfunc("find " + inputDir + " -type f -name 'LAI_CA_c_gls_LAI-RT6*_GLOBE_*.nc'")
  wgtFile = "lai_to_lis9km_bilinear_wgt.nc"
  
  firstIter = False   ; flag to detect first iteration
  ;-------------------------------------------------
  ; Loop over files
  ;-------------------------------------------------
  do i = 0, dimsizes(files)-1
    infile = files(i)
	; split path to get filename
	parts = str_split(infile,"/")
	; get last element safely
	n = dimsizes(parts)
	base = parts(n-1)    ; last element

	; Characters 14 to 17 (0-based counting starts at 0)
	year_str = str_get_cols(base, 21, 24)
	year = toint(year_str)

	print("Base filename: " + base)
	print("Year: " + year)
    print("This is iteration number: " + i)
    ; Process only years 2015-2019
    if (year.ge.2015 .and. year.le.2019) then
      print("Processing: " + base + " (year " + year + ")")

      ;-------------------------------------------------
      ; Open source LAI file
      ;-------------------------------------------------
      fS = addfile(infile,"r")
      srcLAI = fS->LAI        ; raw DN (ubyte)
      srcLat = fS->lat
      srcLon = fS->lon
      srcTime = fS->time  ; this is the double time variable
      
      ;-------------------------------------------------
      ; Set ESMF regrid options
      ;-------------------------------------------------
      Opt = True
      Opt@DstGridLat     = targetLat
      Opt@DstGridLon     = targetLon
      Opt@InterpMethod   = "bilinear"     ; or "conserve"
      Opt@SrcRegional    = False          ; global source grid
      Opt@DstRegional    = True
      Opt@ForceOverwrite = True
      Opt@Debug          = True
      Opt@WgtFileName	 = wgtFile
      Opt@SrcFillValue = srcLAI@_FillValue
      Opt@CopyVarCoords  = False      	
      ;-------------------------------------------------
      ; Regrid
      ;-------------------------------------------------
      ;-------------------------------------------------
      ; First iteration: generate weights using ESMF_regrid
      ; Subsequent iterations: reuse weights
      ;-------------------------------------------------
      if (firstIter) then
        Opt@SkipWgtGen     = False   ; generate weights

        lai_regrid = ESMF_regrid(srcLAI, Opt)
        firstIter = False
      else

        lai_regrid = ESMF_regrid_with_weights(srcLAI, wgtFile, Opt)

      end if

      print("Now printing varsummary of lai_regrid: ") 
      printVarSummary(lai_regrid)
        ;-------------------------------------------------
	; Open/create output file
	;-------------------------------------------------
	outFile = outputDir + "/" + base
	fout = addfile(outFile, "c")
	time = srcTime
        printVarSummary(time) ; check type: should be double/float 
	lat  = targetLat
	lon  = targetLon
	nlat = dimsizes(lat)
        nlon = dimsizes(lat)
	print("nlat: " + nlat )
        print("nlon: " + nlon )
	LAI = lai_regrid
        ; 3. Explicitly enter Define Mode (recommended for efficiency)
	  setfileoption(fout, "DefineMode", True)

	; 4. PREDEFINE DIMENSIONS (filedimdef)
	; Use -1 for an unlimited dimension (typically 'time')
	dimNames = (/"time", "x", "y"/)
	dimSizes = (/ -1   ,  nlat(0)  , nlon(1)  /)
	dimUnlim = (/ True , False, False/)
	filedimdef(fout, dimNames, dimSizes, dimUnlim)

	; 5. PREDEFINE VARIABLES (filevardef)
	filevardef(fout, "time", typeof(time), "time")
	filevardef(fout, "lat",  typeof(lat),  (/"x","y"/))
	filevardef(fout, "lon",  typeof(lon),  (/"x","y"/))
	filevardef(fout, "LAI", typeof(LAI), (/"time", "x", "y"/))

	; 6. PREDEFINE ATTRIBUTES (filevarattdef)
	LAIAtt = True
	LAIAtt@units = ""
	LAIAtt@long_name = "Leaf Area Index"
        ;LAIAtt@missing_value = srcLAI@missing_value
        ;LAIAtt@_FillValue = srcLAI@_FillValue
        LAIAtt@scale_factor = srcLAI@scale_factor
        LAIAtt@add_offset = srcLAI@add_offset
	filevarattdef(fout, "LAI", LAIAtt)
        
	; Set time attribs
        TimeAtt = True
        TimeAtt@units = "days since 1970-01-01 00:00:00"
        TimeAtt@calendar = "standard"   ; or "gregorian", etc.
        filevarattdef(fout, "time", TimeAtt)
	
	; 7. Exit Define Mode and write data
	setfileoption(fout, "DefineMode", False)

        fout->time = (/time/)
  	fout->lat  = (/lat/)
  	fout->lon  = (/lon/)
  	fout->LAI = (/LAI/)
      delete(fS)
      delete(fout)
    end if
  end do

  print("All files processed successfully!")
end

