"""The southern headland at the tide line, shared by the sand mesh and foam bake.

Coordinates are metres in the bay atlas (X east, Z south). The narrow throat
leaves two boardwalks visible on approach. The west beach opens towards the
sunrise ferry lane, clear of the low opening crane shot.
"""


def shore():
    from estuary import rounded
    outline = [(-7,356), (7,358), (17,365), (29,372), (33,388), (41,400),
               (46,416), (44,427), (37,435), (22,438), (11,446), (-3,447),
               (-20,440), (-25,435), (-37,434), (-42,425), (-36,404),
               (-39,391), (-34,381), (-21,374), (-17,364)]
    return rounded(outline, 7.7, 5)
