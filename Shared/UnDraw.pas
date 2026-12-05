unit UnDraw;

interface
uses OpenGL,UnNormal,UnBuildTexture;
procedure DrawScene;
var
 UgolX,UgolY:real;
 temp:real;
 vector:Tvector;
 quadObj : GLUquadricObj;






const
 LIGHT_DIFF:array[0..3] of glFloat =(1,1,1,1);
 LIGHT_SPEC:array[0..3] of glFloat =(1,1,1,1);
 LIGHT_AMBI:array[0..3] of glFloat =(1,1,1,1);
 DATA:array[0..3] of glFloat = (1,1,1,0.5);
 mode : (POINT, LINE, FILL, SILHOUETTE) = FILL;

implementation
procedure DrawScene;

//var
//cisloto4ek,cislolinii: integer;

begin

   glClear (GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);      
 glPushMatrix;

 glTranslatef(0,0,-5);

 glRotatef(UgolX,1,0,0);
 glRotatef(UgolY,0,1,0);

 glColor3f (0.0, 0.0, 0.0);     




 glRotatef (90.0, 1.0, 0.0, 0.0);

 case mode of
   POINT : gluQuadricDrawStyle (quadObj, GLU_POINT);
   LINE  : gluQuadricDrawStyle (quadObj, GLU_LINE);
   FILL  : gluQuadricDrawStyle (quadObj, GLU_FILL);
   SILHOUETTE : gluQuadricDrawStyle (quadObj, GLU_SILHOUETTE);
 end;

 gluSphere (quadObj, 1.0, 10, 10);

 glPopMatrix;


end;


end.
