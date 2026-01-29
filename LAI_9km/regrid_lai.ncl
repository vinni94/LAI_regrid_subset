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
  
  firstIter = True   ; flag to detect first iteration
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

    ; Process only years 2015-2019
    if (year.ge.2015 .and. year.le.2019) then
      print("Processing: " + base + " (year " + year + ")")

      ;-------------------------------------------------
      ; Open source LAI file
      ;-------------------------------------------------
      fS = addfile(infile,"r")
      srcLAI = fS->LAI      ; 1D lat/lon grid
      srcLat = fS->lat
      srcLon = fS->lon

      ;-------------------------------------------------
      ; Set ESMF regrid options
      ;-------------------------------------------------
      Opt = True
      Opt@DstGridLat     = targetLat
      Opt@DstGridLon     = targetLon
      Opt@InterpMethod   = "bilinear"    ; or "bilinear"
      Opt@SrcRegional    = False          ; global source grid
      Opt@DstRegional    = True
      Opt@ForceOverwrite = True
      Opt@Debug          = True
      Opt@WgtFileName	 = wgtFile
      Opt@CopyVarCoords  = False		
      ;-------------------------------------------------
      ; Regrid
      ;-------------------------------------------------
      ;-------------------------------------------------
      ; First iteration: generate weights using ESMF_regrid
      ; Subsequent iterations: reuse weights
      ;-------------------------------------------------
      if (firstIter) then
        Opt@ForceOverwrite = True    ; overwrite if files exist
        Opt@SkipWgtGen     = False   ; generate weights
        lai_regrid = ESMF_regrid(srcLAI, Opt)
        firstIter = False
      else
        lai_regrid = ESMF_regrid_with_weights(srcLAI, wgtFile, True)
      end if

      ;-------------------------------------------------
      ; Save output
      ;-------------------------------------------------
      outFile = outputDir + "/" + base
      fout = addfile(outFile,"c")
      fout->LAI = lai_regrid

      delete(fS)
      delete(fout)
    end if
  end do

  print("All files processed successfully!")
end

