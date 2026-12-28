import '../../../nucleo/marketplace/dominio/dominio.dart' show Lote;
import '../../../nucleo/ui/imagenes_campo.dart';

/// La foto con la que se muestra una propiedad: la primera que el cliente
/// subió de su terreno o, sin fotos, la genérica del campo. La URL es firmada
/// y vence: quien la pinta usa [ImagenesCampo.cultivoGenerico] de respaldo.
String fotoDePropiedad(Lote lote) => lote.fotos.isEmpty
    ? ImagenesCampo.cultivoGenerico
    : lote.fotos.first.urlParaLista;
