let((cv lab purp ht segs bb cx cy)
  cv = dbOpenCellViewByType("baseball_lib" "scorekeeper_top" "layout" nil "a")
  lab = car(setof(s cv~>shapes s~>objType == "label" && s~>theLabel == "clk"))
  purp = if(lab lab~>purpose "pin")
  ht   = if(lab lab~>height 0.5)
  segs = setof(s cv~>shapes
           member(s~>objType list("rect" "path" "polygon")) && s~>layerName == "Metal5" &&
           (xCoord(upperRight(s~>bBox)) - xCoord(lowerLeft(s~>bBox))) > 20.0 &&
           abs((yCoord(upperRight(s~>bBox)) - yCoord(lowerLeft(s~>bBox))) - 2.0) < 0.3)
  segs = sort(segs lambda((a b) yCoord(lowerLeft(a~>bBox)) > yCoord(lowerLeft(b~>bBox))))
  printf("Found %d Metal5 ring segments; label purpose = %s\n" length(segs) purp)
  if(length(segs) < 2 then
    printf("ERROR: could not find the power ring on Metal5 -- nothing changed\n")
  else
    foreach(pair list(list(car(segs) "VSS") list(cadr(segs) "VDD"))
      bb = car(pair)~>bBox
      cx = (xCoord(lowerLeft(bb)) + xCoord(upperRight(bb))) / 2.0
      cy = (yCoord(lowerLeft(bb)) + yCoord(upperRight(bb))) / 2.0
      dbCreateLabel(cv list("Metal5" purp) cx:cy cadr(pair) "centerCenter" "R0" "roman" ht)
      printf("  added %s label at (%g, %g)\n" cadr(pair) cx cy))
    dbSave(cv)
    printf("Saved. Now rerun Pegasus LVS.\n"))
  t)
