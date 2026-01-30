begin
  ; 1. Setup sample data
  time = fspan(1, 10, 10)
  lat  = fspan(-90, 90, 19)
  lon  = fspan(-180, 180, 36)
  data = random_uniform(0, 30, (/10, 19, 36/))

  ; 2. Initialize file
  filename = "predefined_output.nc"
  system("rm -f " + filename)
  fout = addfile(filename, "c")

  ; 3. Explicitly enter Define Mode (recommended for efficiency)
  setfileoption(fout, "DefineMode", True)

  ; 4. PREDEFINE DIMENSIONS (filedimdef)
  ; Use -1 for an unlimited dimension (typically 'time')
  dimNames = (/"time", "lat", "lon"/)
  dimSizes = (/ -1   , 19   , 36   /)
  dimUnlim = (/ True , False, False/)
  filedimdef(fout, dimNames, dimSizes, dimUnlim)

  ; 5. PREDEFINE VARIABLES (filevardef)
  filevardef(fout, "time", typeof(time), "time")
  filevardef(fout, "lat",  typeof(lat),  "lat")
  filevardef(fout, "lon",  typeof(lon),  "lon")
  filevardef(fout, "temp", typeof(data), (/"time", "lat", "lon"/))

  ; 6. PREDEFINE ATTRIBUTES (filevarattdef)
  tempAtt = True
  tempAtt@units = "degC"
  tempAtt@long_name = "Surface Temperature"
  filevarattdef(fout, "temp", tempAtt)

  ; 7. Exit Define Mode and write data
  setfileoption(fout, "DefineMode", False)

  ; Use (/) to write ONLY data values to the predefined space
  fout->time = (/time/)
  fout->lat  = (/lat/)
  fout->lon  = (/lon/)
  fout->temp = (/data/)

  print("File '" + filename + "' created successfully.")
end

