# AOSA 第一卷：图像文字补看（2026-12-21）

依据官网原始 PNG 实际查看以下三幅图，下载仅为临时查看，结束后删除；这是补看样本，并非逐字补核此前所有模糊图注。

- [HDFS 创建文件](https://aosabook.org/static/hdfs/CreateFile.png)：客户端以 addBlock(src) 向 NameNode 请求，write 进入三个 DataNode 串联的数据管线；各 DataNode 有 Blocks Received 指向 NameNode 的箭头。图中 Cluster 是服务器范围，非客户端。
- [VTK 数据对象类](https://aosabook.org/static/vtk/dataclasses.png)：vtkObjectBase、vtkObject、vtkDataObject 之间是继承链；vtkDataObject 连接 vtkDataSet、vtkCompositeDataSet 等类型。图中 vtkGraph 下有 vtkDirectedGraph 和 vtkUndirectedGraph，右侧列出 vtkImageData、vtkPointSet、vtkRectilinearGrid 等；关系箭头指向父类。
- [Riak 监督树](https://aosabook.org/static/riak/supervision-tree.png)：Riak Node 连到 riak_core、riak_kv、Webmachine、erlang_js 和 Bitcask_storage_engine；riak_core 向 node watcher、gossip、ring manager、ring events、node supervisor 等分支，其中 webmachine_mochiweb 与请求进程相连，riak_core_node_sup 与虚拟节点相连。

上述原图尺寸分别为 336×188、495×366、431×280。既有进度报告已记录全书 121 幅图曾按批目视查看；当时未逐字辨认的其他细小或透明标号，本次不宣称全部核清。未重新执行代码或性能实验。
